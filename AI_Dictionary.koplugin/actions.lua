local Device = require("device")
local _ = require("gettext")

local ErrorBoundary = require("error_boundary")
local DictionaryPrompt = require("dictionary_prompt")
local Config = require("configuration_manager")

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

function Actions.translate(plugin, reader_highlight_instance)
  -- The language is read at query time, so a change in the settings applies to the next translation.
  local language = Config.get_translation_language()
  return plugin:Query(reader_highlight_instance, "AI Translate", false,
    "I'm reading '{title}' by '{author}'{chapter}. This is my selected text: \n'{selection}'\n" ..
    "This is the context where it appears; use it only to choose the right meaning, and don't translate it: '...{context}...'\n" ..
    "Translate all of the selected text into " .. language .. ". " ..
    "Reply with the translation only, with no notes or alternatives. Don't wrap it in quotation marks, " ..
    "but keep the quotation marks that are part of the text, as in dialogue.")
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

  plugin.ui.highlight:addToHighlightDialog("aidictionary_4", ErrorBoundary.wrap("build AI Translate action", function(reader_highlight_instance)
    return {
      text = _("AI Translate"),
      enabled = Device:hasClipboard(),
      callback = function()
        Actions.translate(plugin, reader_highlight_instance)
      end,
    }
  end))
end

return Actions
