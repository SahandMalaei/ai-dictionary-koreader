-- Run from the repository root: luajit tests/prompt_language_spec.lua
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path

local language = "fr"
package.loaded.gettext = setmetatable({ current_lang = language }, {
  __call = function(_, value) return value end,
})
package.loaded.device = { hasClipboard = function() return true end }
package.loaded.logger = { err = function() end }
package.loaded.configuration_manager = {
  get_output_language = function() return "English" end,
}

local PromptI18n = require("prompt_i18n")
local Actions = require("actions")
local DeepDive = require("deep_dive")
local DictionaryPrompt = require("dictionary_prompt")

local function assert_contains(text, value)
  assert(text:find(value, 1, true), text .. "\nmissing " .. value)
end

assert(PromptI18n.language() == "fr")
assert(PromptI18n.language_name() == "français")
assert_contains(PromptI18n.explain(), "Je lis")
assert_contains(PromptI18n.explain(), "réponds en français")
assert(not PromptI18n.explain():find("I'm reading", 1, true))
assert_contains(PromptI18n.simplify(), "simplifie-le")
assert_contains(DeepDive.build_prompt({ "royaume", "couronne" }), "couronne")
assert_contains(DeepDive.build_prompt({ "royaume", "couronne" }), "réponds en français")
assert_contains(DictionaryPrompt.for_book_selection(), "lecteur avancé de français")
assert_contains(DictionaryPrompt.for_book_selection(), "Définition")
assert(not DictionaryPrompt.for_book_selection():find("American (US) English", 1, true))
assert_contains(PromptI18n.unknown_author(), "Auteur inconnu")
assert_contains(PromptI18n.chapter_clause("Le roi"), "chapitre/partie")
assert_contains(PromptI18n.report("Aujourd'hui", "Consultation : château"), "en français")
assert_contains(PromptI18n.word_sense_system("Basic", "français"), "niveau de base")
assert(PromptI18n.word_sense_system("Basic", "français"):find('"entries"', 1, true))

package.loaded.gettext.current_lang = "en"
assert(PromptI18n.language() == "en")
assert_contains(PromptI18n.explain(), "I'm reading")

local sent
local plugin = {
  Query = function(_, _, _, _, prompt) sent = prompt end,
  ui = { highlight = { addToHighlightDialog = function() end } },
}
Actions.explain(plugin, {})
assert_contains(sent, "I'm reading")

package.loaded.gettext.current_lang = "fr"
Actions.explain(plugin, {})
assert_contains(sent, "Je lis")
assert(not sent:find("I'm reading", 1, true))

print("prompt_language_spec: plugin language selects the prompt")
