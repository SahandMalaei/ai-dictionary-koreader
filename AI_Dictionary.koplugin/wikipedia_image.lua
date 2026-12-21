local http = require("socket.http")
local https = require("ssl.https")
local Blitbuffer = require("ffi/blitbuffer")
local Screen = require("device").screen
local json = require("json")
local RenderImage = require("ui/renderimage")
local socket_url = require("socket.url")

local WikipediaImage = {}

local REQUEST_TIMEOUT_SECONDS = require("constants").network.request_timeout_seconds
local MAX_IMAGE_BYTES = 8 * 4096 * 4096
local BOX_SIZE = math.max(1, math.floor(math.min(Screen:getWidth(), Screen:getHeight()) * 0.2 + 0.5))
local BORDER_SIZE = 1
local TEXT_PADDING_LEFT = 8
local BUFFER_WIDTH = BOX_SIZE + TEXT_PADDING_LEFT
local METADATA_OPEN = "<aidictionary-wikipedia>"
local METADATA_CLOSE = "</aidictionary-wikipedia>"

local function wikipedia_language()
  local ok_labels, labels = pcall(require, "dictionary_labels")
  local ok_config, config = pcall(require, "configuration_manager")
  if ok_labels and ok_config and type(labels.code_from_output_language) == "function" then
    return labels.code_from_output_language(config.get_output_language())
  end
  return "en"
end

function WikipediaImage.language()
  return wikipedia_language()
end

local function build_prompt_suffix(subject)
  local language = wikipedia_language()
  return [[

Before the user-visible answer, output exactly one metadata line in this form:
<aidictionary-wikipedia>FULL title of the article on the ]] .. language .. [[ Wikipedia, plus a disambiguation hint if necessary (e.g. (Video Game)), or None</aidictionary-wikipedia>
Choose a title only when ]] .. subject .. [[ can be represented accurately by one specific subject that definitely has an article on the ]] .. language .. [[ Wikipedia with a representative lead image (strong candidates: famous people, tools, companies, games, movies, books, food items, animals and vegetables). Otherwise use None. Output this metadata line first, then follow all the original answer instructions exactly.]]
end

function WikipediaImage.prompt_suffix()
  return build_prompt_suffix("the selected text")
end

function WikipediaImage.prompt_suffix_for_deep_dive(focus)
  focus = tostring(focus or ""):gsub("[%c%s]+", " "):gsub("^%s+", ""):gsub("%s+$", "")
  if focus == "" then return WikipediaImage.prompt_suffix() end
  return build_prompt_suffix(
    'the current deep-dive focus "' .. focus ..
    '" (not the original selected text or any previous step)'
  )
end

function WikipediaImage.required_viewport_height()
  -- TextBoxWidget limits an image to half of its viewport.
  return BOX_SIZE * 2
end

https.TIMEOUT = REQUEST_TIMEOUT_SECONDS
http.TIMEOUT = REQUEST_TIMEOUT_SECONDS

local function paint_outline(bb)
  local color = Blitbuffer.COLOR_DARK_GRAY
  bb:paintRect(TEXT_PADDING_LEFT, 0, BOX_SIZE, BORDER_SIZE, color)
  bb:paintRect(TEXT_PADDING_LEFT, BOX_SIZE - BORDER_SIZE, BOX_SIZE, BORDER_SIZE, color)
  bb:paintRect(TEXT_PADDING_LEFT, 0, BORDER_SIZE, BOX_SIZE, color)
  bb:paintRect(TEXT_PADDING_LEFT + BOX_SIZE - BORDER_SIZE, 0, BORDER_SIZE, BOX_SIZE, color)
end

local function request_client(url)
  if url:lower():sub(1, 7) == "http://" then
    return http.request
  end
  return https.request
end

local function get(url, accept, cancelled)
  local chunks = {}
  local size = 0
  local _, code = request_client(url) {
    url = url,
    method = "GET",
    headers = {
      ["Accept"] = accept,
      ["User-Agent"] = "AI-Dictionary-KOReader/experimental-wikipedia-image",
    },
    sink = function(chunk)
      if cancelled() then
        return nil, "cancelled"
      end
      if not chunk then
        return 1
      end
      size = size + #chunk
      if size > MAX_IMAGE_BYTES then
        return nil, "image too large"
      end
      chunks[#chunks + 1] = chunk
      return 1
    end,
  }
  if cancelled() or tostring(code) ~= "200" then
    return nil
  end
  return table.concat(chunks)
end

local function clean_title(answer)
  if type(answer) ~= "string" then
    return nil
  end
  local title = answer:gsub("^%s+", ""):gsub("%s+$", "")
  title = title:gsub('^"(.-)"$', "%1")
  if title:lower() == "none" or title == "" or title:find("[\r\n]") or #title > 120 then
    return nil
  end
  return title
end

function WikipediaImage.parse_response(response)
  if type(response) ~= "string" then
    return nil, "", false
  end
  local start_at = response:find(METADATA_OPEN, 1, true)
  if not start_at then
    return nil, "", false
  end
  local value_start = start_at + #METADATA_OPEN
  local close_at = response:find(METADATA_CLOSE, value_start, true)
  if not close_at then
    return nil, "", false
  end
  local title = clean_title(response:sub(value_start, close_at - 1))
  local visible = response:sub(close_at + #METADATA_CLOSE):gsub("^[\r\n%s]+", "")
  return title, visible, true
end

function WikipediaImage.strip_metadata_fallback(response)
  response = tostring(response or "")
  local start_at = response:find(METADATA_OPEN, 1, true)
  if not start_at then return response end
  local close_at = response:find(METADATA_CLOSE, start_at + #METADATA_OPEN, true)
  if close_at then
    return (response:sub(1, start_at - 1) .. response:sub(close_at + #METADATA_CLOSE)):gsub("^[\r\n%s]+", "")
  end
  local line_end = response:find("\n", start_at, true)
  if line_end then
    return (response:sub(1, start_at - 1) .. response:sub(line_end + 1)):gsub("^[\r\n%s]+", "")
  end
  return response:sub(1, start_at - 1):gsub("%s+$", "")
end

function WikipediaImage.new_placeholder(title, show_outline)
  local bb = Blitbuffer.new(BUFFER_WIDTH, BOX_SIZE, Blitbuffer.TYPE_BBRGB32)
  bb:fill(Blitbuffer.COLOR_WHITE)
  if show_outline ~= false then
    paint_outline(bb)
  end
  return {
    width = BUFFER_WIDTH,
    height = BOX_SIZE,
    fixed_box_size = BOX_SIZE,
    text_padding_left = TEXT_PADDING_LEFT,
    bb = bb,
    title = title,
    is_placeholder = true,
  }
end

function WikipediaImage.clear_placeholder(image)
  if not image or not image.bb then return end
  image.bb:fill(Blitbuffer.COLOR_WHITE)
  image.title = nil
end

local function find_thumbnail(title, cancelled)
  local api_url = WikipediaImage.thumbnail_api_url(title)
  local body = get(api_url, "application/json", cancelled)
  if not body then
    return nil
  end
  return WikipediaImage.parse_thumbnail_response(body)
end

function WikipediaImage.thumbnail_api_url(title_answer)
  local title = clean_title(title_answer)
  if not title then return nil end
  return "https://" .. wikipedia_language() .. ".wikipedia.org/w/api.php?action=query&format=json&formatversion=2" ..
      "&redirects=1&prop=pageimages&piprop=thumbnail&pilicense=any&pithumbsize=800&titles=" ..
      socket_url.escape(title)
end

function WikipediaImage.parse_thumbnail_response(body)
  local ok, result = pcall(json.decode, body)
  local page = ok and result and result.query and result.query.pages and result.query.pages[1]
  return page and not page.missing and page.thumbnail and page.thumbnail.source or nil
end

local function make_boxed_image(source_bb, title)
  local source_width = source_bb:getWidth()
  local source_height = source_bb:getHeight()
  if source_width < 1 or source_height < 1 then
    source_bb:free()
    return nil
  end
  local inner_size = BOX_SIZE - 2 * BORDER_SIZE
  local scale = math.min(inner_size / source_width, inner_size / source_height)
  local image_width = math.max(1, math.floor(source_width * scale + 0.5))
  local image_height = math.max(1, math.floor(source_height * scale + 0.5))
  -- Keep the downloaded source intact for the full-screen image viewer.
  local scaled_bb
  if image_width == source_width and image_height == source_height then
    scaled_bb = source_bb:copy()
  else
    scaled_bb = RenderImage:scaleBlitBuffer(source_bb, image_width, image_height, false)
  end
  local box_bb = Blitbuffer.new(BUFFER_WIDTH, BOX_SIZE, Blitbuffer.TYPE_BBRGB32)
  box_bb:fill(Blitbuffer.COLOR_WHITE)
  box_bb:blitFrom(
    scaled_bb,
    TEXT_PADDING_LEFT + BORDER_SIZE + math.floor((inner_size - image_width) / 2),
    BORDER_SIZE + math.floor((inner_size - image_height) / 2),
    0,
    0,
    image_width,
    image_height
  )
  scaled_bb:free()
  paint_outline(box_bb)

  -- TextBoxWidget reserves space from image.width/image.height, but paints the
  -- complete image.bb. Keep both dimensions tied to the actual final buffer so
  -- a decoder/scaler returning an unexpected size can never spill into text.
  if box_bb:getWidth() ~= BUFFER_WIDTH or box_bb:getHeight() ~= BOX_SIZE then
    box_bb = RenderImage:scaleBlitBuffer(box_bb, BUFFER_WIDTH, BOX_SIZE)
  end

  return {
    width = box_bb:getWidth(),
    height = box_bb:getHeight(),
    hi_width = source_width,
    hi_height = source_height,
    hi_bb = source_bb,
    fixed_box_size = BOX_SIZE,
    text_padding_left = TEXT_PADDING_LEFT,
    bb = box_bb,
    title = title,
  }
end

function WikipediaImage.free(image)
  if not image then return end
  local bb = image.bb
  local hi_bb = image.hi_bb
  image.bb = nil
  image.hi_bb = nil
  if hi_bb and hi_bb ~= bb and hi_bb.free then hi_bb:free() end
  if bb and bb.free then bb:free() end
end

function WikipediaImage.fetch(title_answer, cancelled)
  local title = clean_title(title_answer)
  if not title or cancelled() then
    return nil
  end
  local data = WikipediaImage.download(title, cancelled)
  if not data or cancelled() then
    return nil
  end
  return WikipediaImage.from_data(data, title)
end

function WikipediaImage.download(title_answer, cancelled)
  cancelled = cancelled or function() return false end
  local title = clean_title(title_answer)
  if not title or cancelled() then return nil end
  local image_url = find_thumbnail(title, cancelled)
  if not image_url or cancelled() then return nil end
  return get(image_url, "image/*", cancelled)
end

function WikipediaImage.from_data(data, title)
  if type(data) ~= "string" or data == "" then return nil end
  local ok, source_bb = pcall(RenderImage.renderImageData, RenderImage, data, #data, false)
  if not ok or not source_bb then
    if source_bb and source_bb.free then source_bb:free() end
    return nil
  end
  local boxed_ok, image = pcall(make_boxed_image, source_bb, title)
  if not boxed_ok then
    if source_bb.free then source_bb:free() end
    return nil
  end
  return image
end

function WikipediaImage.from_file(path, title)
  if type(path) ~= "string" or path == "" then return nil end
  local ok, source_bb = pcall(RenderImage.renderImageFile, RenderImage, path, false)
  if not ok or not source_bb then
    if source_bb and source_bb.free then source_bb:free() end
    return nil
  end
  local boxed_ok, image = pcall(make_boxed_image, source_bb, title)
  if not boxed_ok then
    if source_bb.free then source_bb:free() end
    return nil
  end
  return image
end

return WikipediaImage
