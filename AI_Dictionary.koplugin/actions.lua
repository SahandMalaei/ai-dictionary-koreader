local Device = require("device")
local _ = require("plugin_i18n")

local ErrorBoundary = require("error_boundary")
local DictionaryPrompt = require("dictionary_prompt")
local PromptI18n = require("prompt_i18n")

local Actions = {}

function Actions.explain(plugin, reader_highlight_instance)
  return plugin:Query(reader_highlight_instance, "AI Explain", false,
    PromptI18n.explain())
end

function Actions.dictionary(plugin, reader_highlight_instance)
  return plugin:Query(reader_highlight_instance, "AI Dictionary", true,
    DictionaryPrompt.for_book_selection())
end

function Actions.simplify(plugin, reader_highlight_instance)
  return plugin:Query(reader_highlight_instance, "AI Simplify", false,
    PromptI18n.simplify())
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
end

return Actions
