local Config = require("configuration_manager")
local DictionaryLabels = require("dictionary_labels")
local PromptI18n = require("prompt_i18n")

local DictionaryPrompt = {}

local function answer_language_name()
  if PromptI18n.language() ~= "en" then
    return PromptI18n.language_name()
  end
  return Config.get_output_language() or "English"
end

local function response_instructions()
  local labels = DictionaryLabels.for_code(DictionaryLabels.code_for_answers())
  return PromptI18n.dictionary_instructions(labels)
end

function DictionaryPrompt.for_book_selection()
  return PromptI18n.dictionary_intro_book(answer_language_name()) ..
      response_instructions()
end

function DictionaryPrompt.for_popup_selection(selection, popup_context, book_context)
  return PromptI18n.dictionary_intro_popup(
      answer_language_name(), selection, popup_context, book_context) ..
      response_instructions()
end

return DictionaryPrompt
