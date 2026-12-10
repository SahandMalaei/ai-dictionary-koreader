-- Run from the repository root: luajit tests/dictionary_translation_spec.lua
-- KOReader modules and the plugin's query entry point are mocked; actions.lua, dictionary_prompt.lua and
-- answer_formatter.lua are real.
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path

local errors = {}
package.loaded.device = { hasClipboard = function() return true end }
package.loaded.gettext = function(text) return text end
package.loaded.logger = { err = function(err) errors[#errors + 1] = err end }
local language = "Italian"
package.loaded.configuration_manager = { get_translation_language = function() return language end }

local Actions = require("actions")
local DictionaryPrompt = require("dictionary_prompt")
local AnswerFormatter = require("answer_formatter")

local call, dialog = nil, {}
local plugin = {
  Query = function(_, rhi, title, is_dictionary, query)
    call = { rhi = rhi, title = title, is_dictionary = is_dictionary, query = query }
  end,
  ui = { highlight = { addToHighlightDialog = function(_, id, builder) dialog[id] = builder end } },
}

-- AI Dictionary asks for a Translation line in the configured language, before the Definition.
Actions.dictionary(plugin, "rhi")
assert(call.title == "AI Dictionary" and call.is_dictionary == true and call.rhi == "rhi")
local translation_at = call.query:find("Translation: [The selected text translated into Italian", 1, true)
local definition_at = call.query:find("Definition:", 1, true)
assert(translation_at and definition_at and translation_at < definition_at, "Translation line missing or misplaced")
for _, piece in ipairs({ "{selection}", "{context}", "{title}", "{author}", "{chapter}" }) do
  assert(call.query:find(piece, 1, true), piece)
end

-- The language is read at query time: a change in the settings applies to the next lookup.
language = "Japanese"
Actions.dictionary(plugin, "rhi")
assert(call.query:find("into Japanese", 1, true) and not call.query:find("Italian", 1, true))

-- English (any case) or no language: no Translation line.
for _, none in ipairs({ "English", "english", "", false }) do
  assert(not DictionaryPrompt.for_book_selection(none or nil):find("Translation:", 1, true), tostring(none))
end

-- Lookups made inside an answer popup get the same line.
local popup = DictionaryPrompt.for_popup_selection("word", "popup text", "book text", "Italian")
assert(popup:find("Translation: [The selected text translated into Italian", 1, true))
assert(not DictionaryPrompt.for_popup_selection("word", "popup text", "book text"):find("Translation:", 1, true))

-- The answer shows "Translation:" in bold, like the other section labels.
local _, body = AnswerFormatter.format_dictionary_output("word", "(n.) /w/ (wurd)\nneutral\nTranslation: parola\nDefinition: a unit")
assert(body:find(AnswerFormatter.ptf_bold("Translation:"), 1, true), "Translation label not bold")

-- The selection menu has the three actions and no AI Translate button.
Actions.register(plugin)
assert(dialog.aidictionary_1 and dialog.aidictionary_2 and dialog.aidictionary_3)
assert(dialog.aidictionary_4 == nil, "AI Translate button still registered")
assert(Actions.translate == nil)
assert(#errors == 0, errors[1])
print("dictionary_translation_spec: Translation line, language, popup lookups, bold label and buttons passed")
