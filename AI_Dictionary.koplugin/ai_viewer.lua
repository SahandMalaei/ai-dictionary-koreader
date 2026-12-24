--[[--
Displays some text in a scrollable view.

@usage
    local ai_viewer = AIViewer:new{
        title = _("I can scroll!"),
        text = _("I'll need to be longer than this example to scroll."),
    }
    UIManager:show(ai_viewer)
]]
local BD = require("ui/bidi")
local Blitbuffer = require("ffi/blitbuffer")
local Button = require("ui/widget/button")
local ButtonTable = require("ui/widget/buttontable")
local CenterContainer = require("ui/widget/container/centercontainer")
local CheckButton = require("ui/widget/checkbutton")
local Device = require("device")
local Geom = require("ui/geometry")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local InputDialog = require("ui/widget/inputdialog")
local HistoryOverlay = require("history_overlay")
local LineWidget = require("ui/widget/linewidget")
local MovableContainer = require("ui/widget/container/movablecontainer")
local Notification = require("ui/widget/notification")
local ScrollTextWidget = require("ui/widget/scrolltextwidget")
local TextBoxWidget = require("ui/widget/textboxwidget")
local Size = require("ui/size")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local ErrorBoundary = require("error_boundary")
local PopupLookup = require("popup_lookup")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local T = require("ffi/util").template
local util = require("util")
local _ = require("gettext")
local Screen = Device.screen

local SheetContainer = WidgetContainer:extend{}

function SheetContainer:paintTo(bb, x, y)
  local content_size = self[1]:getSize()
  local content_x = x + math.floor((self.dimen.w - content_size.w) / 2)
  local edge_padding_vertical = self.edge_padding_vertical or 0
  local content_y
  if self.content_y ~= nil then
    content_y = y + self.content_y
  else
    content_y = y + edge_padding_vertical
    if self.anchor ~= "top" then
      content_y = y + (self.dimen.h - content_size.h) - edge_padding_vertical
    end
  end
  self[1]:paintTo(bb, content_x, content_y)
end

function SheetContainer:contentRange()
  local content_size = self[1]:getSize()
  local edge_padding_vertical = self.edge_padding_vertical or 0
  local content_y
  if self.content_y ~= nil then
    content_y = (self.dimen.y or 0) + self.content_y
  else
    content_y = (self.dimen.y or 0) + edge_padding_vertical
    if self.anchor ~= "top" then
      content_y = (self.dimen.y or 0) + self.dimen.h - content_size.h - edge_padding_vertical
    end
  end
  return Geom:new {
    x = (self.dimen.x or 0) + math.floor((self.dimen.w - content_size.w) / 2),
    y = content_y,
    w = content_size.w,
    h = content_size.h,
  }
end

-- Change this value to adjust how many body text lines the bottom sheet reserves.
local DEFAULT_BOTTOM_SHEET_BODY_LINES = 12

-- Change this value to adjust the bottom panel's top button row height later.
-- 0.75 means 75% of the normal KOReader ButtonTable text/content height.
local DEFAULT_BOTTOM_SHEET_BUTTON_HEIGHT_SCALE = 0.95
local DEFAULT_BOTTOM_SHEET_EDGE_PADDING = Screen:scaleBySize(12)
local DEFAULT_BOTTOM_SHEET_SELECTION_PADDING = Screen:scaleBySize(5)
local DEFAULT_ROUNDEDNESS_SIZE = Screen:scaleBySize(0)
local DEFAULT_BUTTON_ROUNDEDNESS_SIZE = 0
local TEXT_LOOKUP_HIGHLIGHT_DELAY_SECONDS = 0.65

-- History navigation appearance. Pixel dimensions scale with the device DPI;
-- the icon font size is scaled by Font. Diameter includes the circular border.
local HISTORY_BUTTON_DIAMETER = Screen:scaleBySize(32) -- outer circle size
local HISTORY_BUTTON_ICON_SIZE = 20 -- arrow font size
local HISTORY_BUTTON_ICON_OFFSET_Y = -Screen:scaleBySize(2) -- negative moves the glyph up
local HISTORY_BUTTON_BORDER_WIDTH = math.max(1, Screen:scaleBySize(1))
local HISTORY_BUTTON_INNER_PADDING = Screen:scaleBySize(2) -- inside the circle
local HISTORY_BUTTON_EDGE_PADDING = Screen:scaleBySize(6) -- left/right inset
local HISTORY_BUTTON_BOTTOM_PADDING = Screen:scaleBySize(6) -- below the circles

local function set_history_button_available(button, available)
  if available then button:enable() else button:disable() end
  -- HistoryOverlay skips unavailable buttons entirely, revealing the content
  -- underneath them without reserving any space in the layout.
  button.hidden = not available
end

local function scale_size(value, scale, minimum)
  return math.max(minimum or 0, math.floor(value * scale + 0.5))
end

local function clamp(value, minimum, maximum)
  if value < minimum then
    return minimum
  end
  if value > maximum then
    return maximum
  end
  return value
end

local function measure_text_line_height(args)
  local probe = TextBoxWidget:new {
    text = "",
    face = args.face,
    fgcolor = args.fgcolor,
    width = args.width,
    height = 1,
    dialog = args.dialog,
    alignment = args.alignment,
    justified = args.justified,
    lang = args.lang,
    para_direction_rtl = args.para_direction_rtl,
    auto_para_direction = args.auto_para_direction,
    alignment_strict = args.alignment_strict,
  }
  local line_height = probe.line_height_px or probe:getSize().h
  if probe.free then
    probe:free(true)
  end
  return line_height
end

local function set_button_table_radius(button_table, radius)
  if not button_table or not button_table.buttons_layout then
    return
  end
  for _, row in ipairs(button_table.buttons_layout) do
    for _, button in ipairs(row) do
      if button.frame then
        button.frame.radius = radius
      elseif button[1] then
        button[1].radius = radius
      end
    end
  end
end

local function make_image_viewer_provider(source_bb)
  local rendered_bb = nil
  return function(scale_factor, max_width, max_height)
    if rendered_bb and rendered_bb.free then
      rendered_bb:free()
      rendered_bb = nil
    end
    if scale_factor == false then
      return
    end

    local source_width = source_bb:getWidth()
    local source_height = source_bb:getHeight()
    local applied_scale = scale_factor
    if applied_scale == 0 then
      applied_scale = math.min(max_width / source_width, max_height / source_height)
    end
    local target_width = math.max(1, math.floor(source_width * applied_scale + 0.5))
    local target_height = math.max(1, math.floor(source_height * applied_scale + 0.5))
    local RenderImage = require("ui/renderimage")
    if target_width == source_width and target_height == source_height then
      rendered_bb = source_bb:copy()
    else
      rendered_bb = RenderImage:scaleBlitBuffer(source_bb, target_width, target_height, false)
    end
    return rendered_bb, applied_scale
  end
end

local AIViewer = InputContainer:extend {
  title = nil,
  text = nil,
  width = nil,
  height = nil,
  buttons_table = nil,
  -- See TextBoxWidget for details about these options
  -- We default to justified and auto_para_direction to adapt
  -- to any kind of text we are given (book descriptions,
  -- bookmarks' text, translation results...).
  -- When used to display more technical text (HTML, CSS,
  -- application logs...), it's best to reset them to false.
  alignment = "left",
  justified = true,
  lang = nil,
  para_direction_rtl = nil,
  auto_para_direction = true,
  alignment_strict = false,

  title_face = nil,               -- use default from TitleBar
  title_multilines = nil,         -- see TitleBar for details
  title_shrink_font_to_fit = nil, -- see TitleBar for details
  text_face = Font:getFace("xx_smallinfofont", 17),
  header_text = nil,
  header_face = nil,
  header_spacing = Size.padding.small,
  fgcolor = Blitbuffer.COLOR_BLACK,
  text_padding = Size.padding.large,
  text_margin = Size.margin.small,
  button_padding = Size.padding.default,
  default_button_fgcolor = Blitbuffer.Color8(0x22),
  -- Bottom row with Close, Find buttons. Also added when no caller's buttons defined.
  add_default_buttons = nil,
  default_hold_callback = nil,   -- on each default button
  find_centered_lines_count = 5, -- line with find results to be not far from the center

  onAskQuestion = nil,
  onPronunciation = nil,
  onSaveNote = nil,
  save_note_enabled = false,
  onDeepDive = nil,
  deep_dive_focus = nil,
  text_selection_callback = nil,
  text_selection_started_callback = nil,
  text_lookup_enabled = false,
  lookup_session = nil,
  lookup_history = nil,
  onHistoryNavigate = nil,
  pending_text_lookup = nil,

  benedict = nil,
  tts_request = nil,
  stream_cancel = nil,
  auxiliary_cancel = nil,
  images = nil,
  user_scroll_enabled = true,

  bottom_sheet = nil,
  bottom_sheet_position = "bottom",
  bottom_sheet_body_lines = DEFAULT_BOTTOM_SHEET_BODY_LINES,
  bottom_sheet_min_body_height = nil,
  bottom_sheet_button_height_scale = DEFAULT_BOTTOM_SHEET_BUTTON_HEIGHT_SCALE,
  bottom_sheet_edge_padding_horizontal = DEFAULT_BOTTOM_SHEET_EDGE_PADDING,
  bottom_sheet_edge_padding_vertical = DEFAULT_BOTTOM_SHEET_EDGE_PADDING,
  bottom_sheet_selection_padding = DEFAULT_BOTTOM_SHEET_SELECTION_PADDING,
  bottom_sheet_selection_bounds = nil,
}

function AIViewer:init()
  -- calculate window dimension
  self.align = "center"
  local screen_width = Screen:getWidth()
  local screen_height = Screen:getHeight()
  local bottom_sheet_padding_h = self.bottom_sheet and (self.bottom_sheet_edge_padding_horizontal or 0) or 0
  local bottom_sheet_padding_v = self.bottom_sheet and (self.bottom_sheet_edge_padding_vertical or 0) or 0
  local bottom_sheet_selection_padding = self.bottom_sheet and (self.bottom_sheet_selection_padding or 0) or 0
  local bottom_sheet_border_size = self.bottom_sheet and Size.line.thick or 0
  local bottom_sheet_max_height = math.max(1, screen_height - 2 * bottom_sheet_padding_v - 2 * bottom_sheet_border_size)
  local bottom_sheet_content_y = nil
  if self.bottom_sheet_position ~= "top" then
    self.bottom_sheet_position = "bottom"
  end
  self.region = Geom:new {
    x = 0, y = 0,
    w = screen_width,
    h = screen_height,
  }
  if self.bottom_sheet then
    self.width = math.max(1, screen_width - 2 * bottom_sheet_padding_h)
  else
    local standardWidth = math.min(screen_width, screen_height) - Screen:scaleBySize(30)
    self.width = standardWidth
    self.height = standardWidth
  end

  self._find_next = false
  self._find_next_button = false
  self._old_virtual_line_num = 1

  if Device:hasKeys() then
    self.key_events.Close = { { Device.input.group.Back } }
  end

  local top_separator_height = 0
  local button_separator = nil
  local button_separator_height = 0
  if self.bottom_sheet then
    button_separator_height = (Size.line and Size.line.thin) or 1
    button_separator = LineWidget:new {
      dimen = Geom:new { w = self.width, h = button_separator_height },
      background = Blitbuffer.COLOR_GRAY,
    }
  end

  local titlebar = nil
  local titlebar_height = 0
  if not self.bottom_sheet then
    titlebar = TitleBar:new {
      width = self.width,
      align = "left",
      with_bottom_line = true,
      title = self.title,
      title_face = self.title_face,
      title_multilines = self.title_multilines,
      title_shrink_font_to_fit = self.title_shrink_font_to_fit,
      close_callback = function() self:onClose() end,
      show_parent = self,
    }
    titlebar_height = titlebar:getHeight()
  end

  -- Callback to enable/disable buttons, for at-top/at-bottom feedback
  local prev_at_top = false -- Buttons were created enabled
  local prev_at_bottom = false
  local function button_update(id, enable)
    local button = self.button_table:getButtonById(id)
    if button then
      if enable then
        button:enable()
      else
        button:disable()
      end
      button:refresh()
    end
  end
  self._buttons_scroll_callback = function(low, high)
    if prev_at_top and low > 0 then
      button_update("top", true)
      prev_at_top = false
    elseif not prev_at_top and low <= 0 then
      button_update("top", false)
      prev_at_top = true
    end
    if prev_at_bottom and high < 1 then
      button_update("bottom", true)
      prev_at_bottom = false
    elseif not prev_at_bottom and high >= 1 then
      button_update("bottom", false)
      prev_at_bottom = true
    end
  end

  -- buttons
  local default_buttons =
  {
    {
      text = _("↻"),
      callback = function()
        self:Regenerate()
      end,
      hold_callback = self.default_hold_callback,
    },
  }
  if self.onSaveNote then
    table.insert(default_buttons, {
      id = "save_note",
      text = "\u{F044}", -- Font Awesome pencil-square-o from KOReader's symbol font
      enabled = self.save_note_enabled == true,
      callback = function()
        self:SaveAsNote()
      end,
      hold_callback = self.default_hold_callback,
    })
  end
  if self.onPronunciation then
    table.insert(default_buttons, {
      text = _("🔉"),
      callback = function()
        if not self:isTextLookupPending() then
          self.onPronunciation()
        end
      end,
      hold_callback = self.default_hold_callback,
    })
  end
  table.insert(default_buttons, {
    text = _("✕"),
    callback = function()
      self:onClose()
    end,
    hold_callback = self.default_hold_callback,
  })
  if self.bottom_sheet then
    local button_height_scale = self.bottom_sheet_button_height_scale or DEFAULT_BOTTOM_SHEET_BUTTON_HEIGHT_SCALE
    local button_font_size = scale_size(20, button_height_scale, 1)
    local button_content_height = Screen:scaleBySize(button_font_size)
    for _, button in ipairs(default_buttons) do
      button.font_size = button.font_size or button_font_size
      button.height = button.height or button_content_height
    end
  end
  local buttons = self.buttons_table or {}
  local default_buttons_row_index = nil
  if self.add_default_buttons or not self.buttons_table then
    default_buttons_row_index = #buttons + 1
    table.insert(buttons, default_buttons)
  end
  local button_table_width = self.width - 2 * self.button_padding
  local button_table_sep_width = nil
  local button_table_zero_sep = not self.bottom_sheet
  local function make_button_table()
    return ButtonTable:new {
      width = button_table_width,
      buttons = buttons,
      sep_width = button_table_sep_width,
      zero_sep = button_table_zero_sep,
      show_parent = self,
    }
  end
  if self.bottom_sheet then
    local button_height_scale = self.bottom_sheet_button_height_scale or DEFAULT_BOTTOM_SHEET_BUTTON_HEIGHT_SCALE
    local original_buttontable_padding = Size.padding.buttontable
    local original_vertical_span = Size.span.vertical_default
    Size.padding.buttontable = scale_size(original_buttontable_padding, button_height_scale)
    Size.span.vertical_default = scale_size(original_vertical_span, button_height_scale)
    button_table_sep_width = scale_size(Size.line.medium, button_height_scale, 1)
    local ok, button_table = pcall(make_button_table)
    Size.padding.buttontable = original_buttontable_padding
    Size.span.vertical_default = original_vertical_span
    if not ok then
      error(button_table)
    end
    self.button_table = button_table
  else
    self.button_table = make_button_table()
  end
  set_button_table_radius(self.button_table, DEFAULT_BUTTON_ROUNDEDNESS_SIZE)
  if default_buttons_row_index and self.default_button_fgcolor then
    local default_buttons_row = self.button_table.buttons_layout and self.button_table.buttons_layout[default_buttons_row_index]
    if default_buttons_row then
      for _, button in ipairs(default_buttons_row) do
        if button.text and button.label_widget then
          button.label_widget.fgcolor = self.default_button_fgcolor
          if button.label_widget.update then
            button.label_widget:update()
          end
        end
      end
    end
  end

  local text_padding_h = self.text_padding
  local text_padding_v = self.text_padding
  if self.bottom_sheet then
    text_padding_h = math.floor(self.text_padding * 2 + 0.5)
  end
  local inner_width = self.width - 2 * text_padding_h - 2 * self.text_margin
  local inner_height = 1
  if self.lookup_history and self.onHistoryNavigate then
    local available_width = self.width - 2 * HISTORY_BUTTON_EDGE_PADDING
    local button_width = math.min(HISTORY_BUTTON_DIAMETER, math.floor(available_width / 2))
    local button_content_height = math.max(1,
      button_width - 2 * (HISTORY_BUTTON_BORDER_WIDTH + HISTORY_BUTTON_INNER_PADDING))
    local function history_button(text, offset)
      local button = Button:new {
        text = text,
        width = button_width,
        height = button_content_height,
        radius = math.floor(button_width / 2),
        bordersize = HISTORY_BUTTON_BORDER_WIDTH,
        padding = HISTORY_BUTTON_INNER_PADDING,
        margin = 0,
        text_font_size = HISTORY_BUTTON_ICON_SIZE,
        show_parent = self,
        callback = function()
          if not self:isTextLookupPending() then self.onHistoryNavigate(offset) end
        end,
      }
      -- Compensate for the font's low chevron baseline. Redistribute vertical
      -- padding so the circle and touch target retain their original dimensions.
      button.frame.padding_top = button.padding_v + HISTORY_BUTTON_ICON_OFFSET_Y
      button.frame.padding_bottom = button.padding_v - HISTORY_BUTTON_ICON_OFFSET_Y
      set_history_button_available(button,
        not self:isTextLookupPending() and self.lookup_history:can_move(offset))
      return button
    end
    self.history_back_button = history_button("\u{2039}", -1)
    self.history_forward_button = history_button("\u{203A}", 1)
  end
  local header_widget = nil
  local header_height = 0
  if self.header_text and self.header_text ~= "" then
    local base_font = self.text_face and self.text_face.orig_font or "xx_smallinfofont"
    local base_size = self.text_face and self.text_face.orig_size or Font.sizemap.xx_smallinfofont
    local header_face = self.header_face or Font:getFace(base_font, math.floor(base_size * 1.3 + 0.5))
    header_widget = TextBoxWidget:new {
      text = self.header_text,
      face = header_face,
      fgcolor = self.fgcolor,
      width = inner_width,
      dialog = self,
      alignment = self.alignment,
      justified = false,
      lang = self.lang,
      para_direction_rtl = self.para_direction_rtl,
      auto_para_direction = self.auto_para_direction,
      alignment_strict = self.alignment_strict,
    }
    header_height = header_widget:getSize().h
  end

  local body_line_height = measure_text_line_height {
    face = self.text_face,
    fgcolor = self.fgcolor,
    width = inner_width,
    dialog = self,
    alignment = self.alignment,
    justified = self.justified,
    lang = self.lang,
    para_direction_rtl = self.para_direction_rtl,
    auto_para_direction = self.auto_para_direction,
    alignment_strict = self.alignment_strict,
  }

  local textw_height
  local non_text_height = top_separator_height + button_separator_height + titlebar_height + self.button_table:getSize().h
  if self.bottom_sheet then
    local minimum_sheet_height = non_text_height + 1
    local body_lines = math.max(1, self.bottom_sheet_body_lines or DEFAULT_BOTTOM_SHEET_BODY_LINES)
    local requested_body_height = body_line_height * body_lines
    if type(self.bottom_sheet_min_body_height) == "number" then
      requested_body_height = math.max(requested_body_height, self.bottom_sheet_min_body_height)
    end
    if self.images then
      for _, image in ipairs(self.images) do
        if image.fixed_box_size then
          -- TextBoxWidget caps images at half a viewport. Give it enough room
          -- to keep the requested image dimensions unchanged.
          requested_body_height = math.max(requested_body_height, image.fixed_box_size * 2)
        end
      end
    end
    textw_height = requested_body_height + 2 * text_padding_v + 2 * self.text_margin
    if header_widget then
      textw_height = textw_height + header_height + self.header_spacing
    end
    self.height = textw_height + non_text_height
    if self.height > bottom_sheet_max_height then
      self.height = math.max(minimum_sheet_height, bottom_sheet_max_height)
      textw_height = self.height - non_text_height
    end
    local selection_bounds = self.bottom_sheet_selection_bounds
    if type(selection_bounds) == "table"
        and type(selection_bounds.top) == "number"
        and type(selection_bounds.bottom) == "number" then
      local space_below = screen_height - bottom_sheet_padding_v - selection_bounds.bottom - bottom_sheet_selection_padding
      local space_above = selection_bounds.top - bottom_sheet_selection_padding - bottom_sheet_padding_v
      local visible_height = self.height + 2 * bottom_sheet_border_size
      if visible_height <= space_below then
        self.bottom_sheet_position = "bottom"
        bottom_sheet_content_y = selection_bounds.bottom + bottom_sheet_selection_padding
      else
        self.bottom_sheet_position = "top"
        if visible_height > space_above then
          self.height = math.max(minimum_sheet_height, space_above - 2 * bottom_sheet_border_size)
          textw_height = self.height - non_text_height
          visible_height = self.height + 2 * bottom_sheet_border_size
        end
        bottom_sheet_content_y = selection_bounds.top - bottom_sheet_selection_padding - visible_height
      end
      bottom_sheet_content_y = clamp(
        bottom_sheet_content_y,
        bottom_sheet_padding_v,
        math.max(bottom_sheet_padding_v, screen_height - bottom_sheet_padding_v - visible_height)
      )
    end
  else
    textw_height = self.height - non_text_height
  end
  if textw_height < 1 then
    textw_height = 1
  end

  inner_height = textw_height - 2 * text_padding_v - 2 * self.text_margin
  if inner_height < 1 then
    inner_height = 1
  end

  local body_height = inner_height
  if header_widget then
    body_height = body_height - header_height - self.header_spacing
  end
  body_height = math.max(1, body_height)

  -- TextBoxWidget may shrink an oversized image descriptor without shrinking
  -- its blitbuffer. Reconcile fixed boxes before layout so the bitmap can never
  -- paint outside the square that the text wraps around.
  if self.images then
    for _, image in ipairs(self.images) do
      if image.fixed_box_size and image.bb then
        local image_padding_left = image.text_padding_left or 0
        local fixed_width = image.fixed_box_size + image_padding_left
        local box_size = math.max(1, math.min(
          image.fixed_box_size,
          math.floor(body_height / 2),
          math.floor((inner_width / 2) * image.fixed_box_size / fixed_width)
        ))
        local image_width = math.max(1, math.floor(fixed_width * box_size / image.fixed_box_size))
        image.width = image_width
        image.height = box_size
        if image.bb:getWidth() ~= image_width or image.bb:getHeight() ~= box_size then
          local RenderImage = require("ui/renderimage")
          image.bb = RenderImage:scaleBlitBuffer(image.bb, image_width, box_size)
        end
      end
    end
  end

  if Device:isTouchDevice() then
    local range = self.region
    local hold_pan_rate = G_reader_settings and G_reader_settings:readSetting("hold_pan_rate")
    if not hold_pan_rate then
      hold_pan_rate = Screen.low_pan_rate and 5.0 or 30.0
    end
    self.ges_events = {
      TapClose = {
        GestureRange:new {
          ges = "tap",
          range = range,
        },
      },
      Swipe = {
        GestureRange:new {
          ges = "swipe",
          range = range,
        },
      },
      MultiSwipe = {
        GestureRange:new {
          ges = "multiswipe",
          range = range,
        },
      },
      -- Allow selection of one or more words (see textboxwidget.lua):
      HoldStartText = {
        GestureRange:new {
          ges = "hold",
          range = range,
        },
      },
      HoldPanText = {
        GestureRange:new {
          ges = "hold_pan",
          range = range,
          rate = hold_pan_rate,
        },
      },
      HoldReleaseText = {
        GestureRange:new {
          ges = "hold_release",
          range = range,
        },
        -- callback function when HoldReleaseText is handled as args
        args = function(text, hold_duration, start_idx, end_idx, to_source_index_func)
          self:handleTextSelection(text, hold_duration, start_idx, end_idx, to_source_index_func)
        end
      },
      -- These will be forwarded to MovableContainer after some checks
      ForwardingTouch = { GestureRange:new { ges = "touch", range = range, }, },
      ForwardingPan = { GestureRange:new { ges = "pan", range = range, }, },
      ForwardingPanRelease = { GestureRange:new { ges = "pan_release", range = range, }, },
    }
  end

  self.scroll_text_w = ScrollTextWidget:new {
    text = self.text,
    images = self.images,
    face = self.text_face,
    fgcolor = self.fgcolor,
    width = inner_width,
    height = body_height,
    dialog = self,
    alignment = self.alignment,
    justified = self.justified,
    lang = self.lang,
    para_direction_rtl = self.para_direction_rtl,
    auto_para_direction = self.auto_para_direction,
    alignment_strict = self.alignment_strict,
    highlight_text_selection = true,
    scroll_callback = self._buttons_scroll_callback,
  }
  if self.scroll_text_w.text_widget then
    local text_widget = self.scroll_text_w.text_widget
    text_widget.onTapImage = function(_, arg, ges)
      return self:showTappedImage(text_widget, ges)
    end

    local on_tap_scroll_text = self.scroll_text_w.onTapScrollText
    self.scroll_text_w.onTapScrollText = function(scroll_widget, arg, ges)
      if self:handleTextLookupTap(text_widget, ges) then
        return true
      end
      return on_tap_scroll_text(scroll_widget, arg, ges)
    end
  end

  local text_group = nil
  if header_widget then
    text_group = VerticalGroup:new {
      header_widget,
      VerticalSpan:new { height = self.header_spacing },
      self.scroll_text_w,
    }
  else
    text_group = self.scroll_text_w
  end
  self.textw = FrameContainer:new {
    padding_left = text_padding_h,
    padding_right = text_padding_h,
    padding_top = text_padding_v,
    padding_bottom = text_padding_v,
    margin = self.text_margin,
    bordersize = 0,
    text_group,
  }
  local content_widget = self.textw
  if self.history_back_button then
    content_widget = HistoryOverlay:new {
      edge_padding = HISTORY_BUTTON_EDGE_PADDING,
      bottom_padding = HISTORY_BUTTON_BOTTOM_PADDING,
      self.textw,
      self.history_back_button,
      self.history_forward_button,
    }
  end

  local frame_widgets = {}
  if self.bottom_sheet then
    local button_row = CenterContainer:new {
      dimen = Geom:new {
        w = self.width,
        h = self.button_table:getSize().h,
      },
      self.button_table,
    }
    if self.bottom_sheet_position == "top" then
      table.insert(frame_widgets, CenterContainer:new {
        dimen = Geom:new {
          w = self.width,
          h = textw_height,
        },
        content_widget,
      })
      table.insert(frame_widgets, button_separator)
      table.insert(frame_widgets, button_row)
    else
      table.insert(frame_widgets, button_row)
      table.insert(frame_widgets, button_separator)
    end
  else
    table.insert(frame_widgets, titlebar)
  end
  if not (self.bottom_sheet and self.bottom_sheet_position == "top") then
    table.insert(frame_widgets, CenterContainer:new {
      dimen = Geom:new {
        w = self.width,
        h = self.bottom_sheet and textw_height or content_widget:getSize().h,
      },
      content_widget,
    })
  end
  if not self.bottom_sheet then
    table.insert(frame_widgets, CenterContainer:new {
      dimen = Geom:new {
        w = self.width,
        h = self.button_table:getSize().h,
      },
      self.button_table,
    })
  end

  self.frame = FrameContainer:new {
    radius = DEFAULT_ROUNDEDNESS_SIZE,
    bordersize = self.bottom_sheet and bottom_sheet_border_size or nil,
    padding = 0,
    margin = 0,
    background = Blitbuffer.COLOR_WHITE,
    color = self.bottom_sheet and Blitbuffer.COLOR_BLACK or nil,
    VerticalGroup:new(frame_widgets)
  }
  if self.bottom_sheet then
    self[1] = SheetContainer:new {
      anchor = self.bottom_sheet_position,
      content_y = bottom_sheet_content_y,
      edge_padding_vertical = bottom_sheet_padding_v,
      dimen = self.region,
      self.frame,
    }
  else
    self.movable = MovableContainer:new {
      -- We'll handle these events ourselves, and call appropriate
      -- MovableContainer's methods when we didn't process the event
      ignore_events = {
        -- These have effects over the text widget, and may
        -- or may not be processed by it
        "swipe", "hold", "hold_release", "hold_pan",
        -- These do not have direct effect over the text widget,
        -- but may happen while selecting text: we need to check
        -- a few things before forwarding them
        "touch", "pan", "pan_release",
      },
      self.frame,
    }
    self[1] = WidgetContainer:new {
      align = self.align,
      dimen = self.region,
      self.movable,
    }
  end
end

function AIViewer:askAnotherQuestion()
  local input_dialog
  input_dialog = InputDialog:new {
    title = _("Ask another question"),
    input = "",
    input_type = "text",
    description = _("Enter your question for ChatGPT."),
    buttons = {
      {
        {
          text = _("Cancel"),
          callback = function()
            UIManager:close(input_dialog)
          end,
        },
        {
          text = _("Ask"),
          is_enter_default = true,
          callback = function()
            local input_text = input_dialog:getInputText()
            if input_text and input_text ~= "" then
              self:onAskQuestion(input_text)
            end
            UIManager:close(input_dialog)
          end,
        },
      },
    },
  }
  UIManager:show(input_dialog)
  input_dialog:onShowKeyboard()
end

function AIViewer:onCloseWidget()
  if self.bottom_sheet then
    UIManager:setDirty(nil, "ui")
    return
  end
  UIManager:setDirty(nil, function()
    return "partial", self.frame.dimen
  end)
end

function AIViewer:onShow()
  if self.bottom_sheet then
    UIManager:setDirty(self, "ui")
    return true
  end
  UIManager:setDirty(self, function()
    return "partial", self.frame.dimen
  end)
  return true
end

function AIViewer:onTapClose(arg, ges_ev)
  local frame_dimen = self.frame.dimen
  if self.bottom_sheet and self[1] and self[1].contentRange then
    frame_dimen = self[1]:contentRange()
  end
  if frame_dimen and ges_ev.pos:notIntersectWith(frame_dimen) then
    self:onClose()
  end
  return true
end

function AIViewer:onMultiSwipe(arg, ges_ev)
  -- For consistency with other fullscreen widgets where swipe south can't be
  -- used to close and where we then allow any multiswipe to close, allow any
  -- multiswipe to close this widget too.
  self:onClose()
  return true
end

function AIViewer:onClose()
  return ErrorBoundary.call("close viewer", function()
    self:cancelPendingTextLookup()
    if self.stream_cancel then
      self.stream_cancel()
      self.stream_cancel = nil
    end
    if self.auxiliary_cancel then
      self.auxiliary_cancel()
      self.auxiliary_cancel = nil
    end
    UIManager:close(self)
    if self.close_callback then
      self.close_callback()
    end
    return true
  end)
end

function AIViewer:Regenerate()
  if self:isTextLookupPending() then return true end
  self.benedict:Regenerate(self)
end

function AIViewer:SaveAsNote()
  if self:isTextLookupPending() or not self.save_note_enabled or not self.onSaveNote then
    return true
  end
  local started, err = self.onSaveNote()
  if not started and err then
    UIManager:show(Notification:new { text = _("Could not save the AI response as a note.") })
    return nil, err
  end
  return true
end

function AIViewer:refreshHistoryButtons()
  if self.lookup_history then
    for offset, button in pairs({ [-1] = self.history_back_button, [1] = self.history_forward_button }) do
      set_history_button_available(button,
        not self:isTextLookupPending() and self.lookup_history:can_move(offset))
    end
  end
  if self.onSaveNote then
    local button = self.button_table:getButtonById("save_note")
    if button then
      if self.save_note_enabled and not self:isTextLookupPending() then
        button:enable()
      else
        button:disable()
      end
    end
  end
  -- Repaint the underlying text as well when an overlay disappears. A direct
  -- Button:refresh() would paint an opaque rectangle over that text.
  UIManager:setDirty(self, "ui")
end

function AIViewer:isTextLookupPending()
  local pending = self.pending_text_lookup
  return pending ~= nil and not pending.cancelled and not pending.completed
end

function AIViewer:cancelPendingTextLookup()
  local pending = self.pending_text_lookup
  if not pending then return end
  pending.cancelled = true
  if pending.action then
    UIManager:unschedule(pending.action)
  end
  self.pending_text_lookup = nil
end

function AIViewer:onSwipe(arg, ges)
  if ges.pos:intersectWith(self.textw.dimen) then
    if not self.user_scroll_enabled then
      return true
    end
    local direction = BD.flipDirectionIfMirroredUILayout(ges.direction)
    if direction == "west" then
      self.scroll_text_w:scrollText(1)
      return true
    elseif direction == "east" then
      self.scroll_text_w:scrollText(-1)
      return true
    else
      -- trigger a full-screen HQ flashing refresh
      UIManager:setDirty(nil, "full")
      -- a long diagonal swipe may also be used for taking a screenshot,
      -- so let it propagate
      return false
    end
  end
  -- Let our MovableContainer handle swipe outside of text
  if self.movable then
    return self.movable:onMovableSwipe(arg, ges)
  end
  return false
end

-- The following handlers are similar to the ones in DictQuickLookup:
-- we just forward to our MoveableContainer the events that our
-- TextBoxWidget has not handled with text selection.
function AIViewer:onHoldStartText(_, ges)
  -- Forward Hold events not processed by TextBoxWidget event handler
  -- to our MovableContainer
  if self.movable then
    return self.movable:onMovableHold(_, ges)
  end
  return false
end

function AIViewer:onHoldPanText(_, ges)
  -- Forward Hold events not processed by TextBoxWidget event handler
  -- to our MovableContainer
  -- We only forward it if we did forward the Touch
  if self.movable and self.movable._touch_pre_pan_was_inside then
    return self.movable:onMovableHoldPan(arg, ges)
  end
end

function AIViewer:onHoldReleaseText(_, ges)
  -- Forward Hold events not processed by TextBoxWidget event handler
  -- to our MovableContainer
  if self.movable then
    return self.movable:onMovableHoldRelease(_, ges)
  end
  return false
end

-- These 3 event processors are just used to forward these events
-- to our MovableContainer, under certain conditions, to avoid
-- unwanted moves of the window while we are selecting text in
-- the definition widget.
function AIViewer:onForwardingTouch(arg, ges)
  if not self.movable then
    return false
  end
  -- This Touch may be used as the Hold we don't get (for example,
  -- when we start our Hold on the bottom buttons)
  if not ges.pos:intersectWith(self.textw.dimen) then
    return self.movable:onMovableTouch(arg, ges)
  else
    -- Ensure this is unset, so we can use it to not forward HoldPan
    self.movable._touch_pre_pan_was_inside = false
  end
end

function AIViewer:onForwardingPan(arg, ges)
  if not self.movable then
    return false
  end
  -- We only forward it if we did forward the Touch or are currently moving
  if self.movable._touch_pre_pan_was_inside or self.movable._moving then
    return self.movable:onMovablePan(arg, ges)
  end
end

function AIViewer:onForwardingPanRelease(arg, ges)
  if not self.movable then
    return false
  end
  -- We can forward onMovablePanRelease() does enough checks
  return self.movable:onMovablePanRelease(arg, ges)
end

function AIViewer:handleTextSelection(text, hold_duration, start_idx, end_idx, to_source_index_func)
  if self:isTextLookupPending() then return end
  if self.text_lookup_enabled and self.text_selection_callback then
    local cleaned_text = PopupLookup.clean_selection(text)
    if cleaned_text == "" then return end
    self.text_lookup_enabled = false
    local text_widget = self.scroll_text_w and self.scroll_text_w.text_widget
    local selection_context = text_widget and PopupLookup.context_from_charlist(
      text_widget.charlist, start_idx, end_idx) or ""
    local callback = self.text_selection_callback
    if self.text_selection_started_callback then
      ErrorBoundary.call("prepare selected popup lookup", self.text_selection_started_callback)
    end
    local pending = { cancelled = false, completed = false }
    pending.action = ErrorBoundary.wrap("start selected popup lookup", function()
      if pending.cancelled then return end
      pending.completed = true
      callback(cleaned_text, selection_context, hold_duration, start_idx, end_idx, to_source_index_func)
    end)
    self.pending_text_lookup = pending
    self:refreshHistoryButtons()
    -- Keep TextBoxWidget's marker-style highlight visible long enough for the
    -- selection to be perceived before replacing the popup with a loading state.
    UIManager:scheduleIn(TEXT_LOOKUP_HIGHLIGHT_DELAY_SECONDS, pending.action)
    return
  end
  if Device:hasClipboard() then
    Device.input.setClipboardText(text)
    UIManager:show(Notification:new {
      text = start_idx == end_idx and _("Word copied to clipboard.")
          or _("Selection copied to clipboard."),
    })
  end
end

function AIViewer:handleTextLookupTap(text_widget, ges)
  if self:isTextLookupPending() then return true end
  if not self.text_lookup_enabled or type(self.text_selection_callback) ~= "function"
      or not text_widget or not ges or not ges.pos then
    return false
  end

  -- Reuse TextBoxWidget's native word-boundary and highlight implementation.
  -- A start/release at the same point selects and visibly marks one word.
  if not text_widget:onHoldStartText(nil, ges) then
    return false
  end
  return text_widget:onHoldReleaseText(function(text, hold_duration, start_idx, end_idx, to_source_index_func)
    self:handleTextSelection(text, hold_duration, start_idx, end_idx, to_source_index_func)
  end, ges) == true
end

function AIViewer:showTappedImage(text_widget, ges)
  return ErrorBoundary.call("show enlarged image", function()
    if not text_widget or not ges or not ges.pos
        or not text_widget.dimen or not text_widget.line_num_to_image then
      return false
    end

    local image = text_widget.line_num_to_image[text_widget.virtual_line_num]
    if not image or image.is_placeholder or not image.bb
        or type(image.width) ~= "number" or type(image.height) ~= "number" then
      return false
    end

    local tap_x = ges.pos.x - (text_widget.dimen.x or 0)
    local tap_y = ges.pos.y - (text_widget.dimen.y or 0)
    if tap_x <= text_widget.width - image.width or tap_x >= text_widget.width
        or tap_y <= 0 or tap_y >= image.height then
      return false
    end

    local ImageViewer = require("ui/widget/imageviewer")
    UIManager:show(ImageViewer:new {
      -- ImageViewer rebuilds its ImageWidget after taps, zooms and rotations.
      -- Give each rebuild a fresh buffer so the retained source stays reusable.
      image = make_image_viewer_provider(image.hi_bb or image.bb),
      image_disposable = false,
      with_title_bar = true,
      title_text = image.title,
      caption = image.caption,
      fullscreen = true,
    })
    return true
  end)
end

function AIViewer:update(new_text, new_header_text, options)
  options = options or {}
  UIManager:close(self)
  local on_deep_dive = self.onDeepDive
  local deep_dive_focus = self.deep_dive_focus
  if options.on_deep_dive ~= nil then
    on_deep_dive = options.on_deep_dive
  end
  if options.deep_dive_focus ~= nil then
    deep_dive_focus = options.deep_dive_focus
  end
  local text_lookup_enabled = self.text_lookup_enabled
  if options.text_lookup_enabled ~= nil then
    text_lookup_enabled = options.text_lookup_enabled
  end
  local user_scroll_enabled = self.user_scroll_enabled
  if options.user_scroll_enabled ~= nil then
    user_scroll_enabled = options.user_scroll_enabled
  end
  local save_note_enabled = self.save_note_enabled
  if options.save_note_enabled ~= nil then
    save_note_enabled = options.save_note_enabled
  end
  local updated_viewer = AIViewer:new {
    title = self.title,
    text = new_text,
    header_text = new_header_text or self.header_text,
    width = self.width,
    height = self.height,
    buttons_table = self.buttons_table,
    onAskQuestion = self.onAskQuestion,
    onPronunciation = self.onPronunciation,
    onSaveNote = self.onSaveNote,
    save_note_enabled = save_note_enabled,
    onDeepDive = on_deep_dive,
    deep_dive_focus = deep_dive_focus,
    text_selection_callback = self.text_selection_callback,
    text_selection_started_callback = self.text_selection_started_callback,
    text_lookup_enabled = text_lookup_enabled,
    lookup_session = self.lookup_session,
    lookup_history = self.lookup_history,
    onHistoryNavigate = self.onHistoryNavigate,
    pending_text_lookup = self:isTextLookupPending() and self.pending_text_lookup or nil,
    benedict = self.benedict,
    tts_request = self.tts_request,
    user_scroll_enabled = user_scroll_enabled,
    close_callback = self.close_callback,
    stream_cancel = self.stream_cancel,
    auxiliary_cancel = self.auxiliary_cancel,
    images = self.images,
    header_face = self.header_face,
    header_spacing = self.header_spacing,
    bottom_sheet = self.bottom_sheet,
    bottom_sheet_position = self.bottom_sheet_position,
    bottom_sheet_body_lines = self.bottom_sheet_body_lines,
    bottom_sheet_min_body_height = self.bottom_sheet_min_body_height,
    bottom_sheet_button_height_scale = self.bottom_sheet_button_height_scale,
    bottom_sheet_edge_padding_horizontal = self.bottom_sheet_edge_padding_horizontal,
    bottom_sheet_edge_padding_vertical = self.bottom_sheet_edge_padding_vertical,
    bottom_sheet_selection_padding = self.bottom_sheet_selection_padding,
    bottom_sheet_selection_bounds = self.bottom_sheet_selection_bounds,
  }
  if options.scroll_to_bottom == true then
    updated_viewer.scroll_text_w:scrollToBottom()
  end
  UIManager:show(updated_viewer)
  return updated_viewer
end

return AIViewer
