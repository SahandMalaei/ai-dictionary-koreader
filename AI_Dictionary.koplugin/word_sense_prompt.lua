local json = require("json")
local Anchor = require("word_sense_anchor")
local PromptI18n = require("prompt_i18n")

local Prompt = {}

function Prompt.messages(page, context, level, language)
  local tokens = {}
  for i, word in ipairs(page.words) do
    tokens[i] = { id = i, text = word.text }
  end
  return {
    {
      role = "system",
      content = PromptI18n.word_sense_system(level, language),
    },
    { role = "user", content = json.encode({ passage_text = context, tokens = tokens }) },
  }
end

local function clean_meaning(value)
  if type(value) ~= "string" or #value > 240 or value:find("[%z\1-\8\11\12\14-\31]") then return end
  value = value:gsub("\194\160", " "):gsub("%s+", " "):match("^%s*(.-)%s*$")
  local count = 0
  for _ in value:gmatch("%S+") do count = count + 1 end
  if count == 0 or count > 5 then return end
  return value
end

function Prompt.validate(decoded, words, source)
  if type(decoded) ~= "table" or type(decoded.entries) ~= "table" then
    return nil, "Expected a JSON object containing entries."
  end
  for key in pairs(decoded.entries) do
    if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > #decoded.entries then
      return nil, "Expected an array of vocabulary entries."
    end
  end
  local entries, valid = {}, 0
  for i, item in ipairs(decoded.entries) do
    if i > 200 or #entries >= 40 then break end
    if type(item) == "table" then
      local first, last = item.first, item.last
      local meaning = clean_meaning(item.meaning)
      if type(first) == "number" and type(last) == "number"
          and first % 1 == 0 and last % 1 == 0 and first >= 1 and last >= first
          and last <= #words and last - first < 12 and meaning
          and type(item.text) == "string" and item.text:find("%S") then
        valid = valid + 1
        local entry = Anchor.resolve(source, words, first, last, item.text)
        local overlaps = false
        for _, previous in ipairs(entries) do
          if entry and Anchor.overlaps(source, entry, previous) then overlaps = true; break end
        end
        if entry and not overlaps then
          entry.meaning = meaning
          entries[#entries + 1] = entry
        end
      end
    end
  end
  -- Malformed entries are failures. Valid but unmatched selections cache empty
  -- coverage, so skipping an underline cannot cause repeated model requests.
  if #decoded.entries > 0 and valid == 0 then return nil, "No valid vocabulary entries." end
  return entries
end

function Prompt.parse(response, words, source)
  if type(response) ~= "string" or #response > 65536 then return nil, "Invalid vocabulary response." end
  local text = response:match("^%s*```%w*%s*(.-)%s*```%s*$") or response
  local ok, decoded = pcall(json.decode, text)
  if not ok then return nil, "Could not decode vocabulary JSON." end
  return Prompt.validate(decoded, words, source)
end

return Prompt
