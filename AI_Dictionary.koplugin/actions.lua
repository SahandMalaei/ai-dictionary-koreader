local Device = require("device")
local _ = require("gettext")

local ErrorBoundary = require("error_boundary")
local DictionaryPrompt = require("dictionary_prompt")

local Actions = {}

function Actions.explain(plugin, reader_highlight_instance)
  return plugin:Query(reader_highlight_instance, "AI Explain", false,
    "I'm reading '{title}' by '{author}'{chapter}. This is my highlighted text: \n'{selection}'\n" ..
    "This is the text context where it appears (use it only as a hint, and don't let it limit your scope): '...{context}...'\n" ..
    "Explain it and dive deep in relation to the book, and help me understand it better (like Amazon Kindle's X-Ray, but more concise). " ..
    "No spoilers if it's fiction. Use Markdown emphasis (*x*) when it helps understanding. Keep your explanation brief (under 90 words, ONLY ONE PARAGRAPH), and ask no questions at the end.")
end

function Actions.dictionary(plugin, reader_highlight_instance)
  return plugin:Query(reader_highlight_instance, "AI Dictionary", true,
    DictionaryPrompt.for_book_selection())
end

function Actions.simplify(plugin, reader_highlight_instance)
  return plugin:Query(reader_highlight_instance, "AI Simplify", false,
    "I'm an advanced language learner. I'm reading '{title}' by '{author}'{chapter}. This is my highlighted text: \n'{selection}'\n" ..
    "This is the context where it appears: '...{context}...'\n" ..
    "Rewrite and simplify it to make it more understandable. Brevity is also important. Give just one output and not several options. Ask no questions at the end.")
end

local function has_reader_selection(dict_popup)
  return dict_popup and not dict_popup.is_wiki
    and dict_popup.highlight ~= nil
    and dict_popup.highlight.selected_text ~= nil
end

local function add_legacy_dictionary_button(plugin, dict_popup, buttons)
  if not has_reader_selection(dict_popup) or type(buttons) ~= "table" then return end

  for _, row in ipairs(buttons) do
    for _, button in ipairs(row) do
      if button.id == "aidictionary" then return end
    end
  end

  table.insert(buttons, {
    {
      text = "",
      enabled = false,
      no_vertical_sep = true,
      callback = function() end,
    },
    {
      id = "aidictionary",
      text = _("AI Dictionary"),
      enabled = Device:hasClipboard(),
      no_vertical_sep = true,
      callback = ErrorBoundary.wrap("run AI Dictionary from dictionary popup", function()
        Actions.dictionary(plugin, dict_popup.highlight)
      end),
    },
    {
      text = "",
      enabled = false,
      no_vertical_sep = true,
      callback = function() end,
    },
  })
end

function Actions.register(plugin)
  plugin.ui.highlight:addToHighlightDialog("aidictionary_1", ErrorBoundary.wrap("build AI Explain action", function(reader_highlight_instance)
    return {
      text = _("AI Explain"),
      enabled = Device:hasClipboard(),
      callback = function()
        Actions.explain(plugin, reader_highlight_instance)
      end,
    }
  end))

  plugin.ui.highlight:addToHighlightDialog("aidictionary_2", ErrorBoundary.wrap("build AI Simplify action", function(reader_highlight_instance)
    return {
      text = _("AI Simplify"),
      enabled = Device:hasClipboard(),
      callback = function()
        Actions.simplify(plugin, reader_highlight_instance)
      end,
    }
  end))

  plugin.ui.highlight:addToHighlightDialog("aidictionary_3", ErrorBoundary.wrap("build AI Dictionary action", function(reader_highlight_instance)
    return {
      text = _("AI Dictionary"),
      enabled = Device:hasClipboard(),
      callback = function()
        Actions.dictionary(plugin, reader_highlight_instance)
      end,
    }
  end))

  local dictionary = plugin.ui.dictionary
  if dictionary then
    if type(dictionary.addToDictButtons) == "function" then
      local show_func = has_reader_selection
      local row_group = "aidictionary_button_row"
      dictionary:addToDictButtons({
        id = "aidictionary_0_spacer",
        text = "",
        enabled = false,
        conditional = true,
        row_group = row_group,
        show_func = show_func,
        callback = function() end,
      })
      dictionary:addToDictButtons({
        id = "aidictionary_1_action",
        text = _("AI Dictionary"),
        enabled = Device:hasClipboard(),
        conditional = true,
        row_group = row_group,
        show_func = show_func,
        callback = ErrorBoundary.wrap("run AI Dictionary from dictionary popup", function(dict_popup)
          Actions.dictionary(plugin, dict_popup.highlight)
        end),
      })
      dictionary:addToDictButtons({
        id = "aidictionary_2_spacer",
        text = "",
        enabled = false,
        conditional = true,
        row_group = row_group,
        show_func = show_func,
        callback = function() end,
      })
    elseif not plugin._aidictionary_legacy_dict_button_hooked then
      local original = plugin.onDictButtonsReady
      plugin.onDictButtonsReady = function(self, dict_popup, buttons, ...)
        local result
        if original then
          result = original(self, dict_popup, buttons, ...)
        end
        ErrorBoundary.call("add AI Dictionary button to dictionary popup",
          add_legacy_dictionary_button, plugin, dict_popup, buttons)
        return result
      end
      plugin._aidictionary_legacy_dict_button_hooked = true
    end
  end
end

return Actions
