-- Run from the repository root: luajit tests/configuration_settings_spec.lua
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path
package.loaded.gettext = function(value) return value end
package.loaded.logger = { err = function(err) error(err) end }
local shown
package.loaded["ui/uimanager"] = {
  show = function(_, dialog) shown = dialog end,
  close = function() end,
}
package.loaded["ui/widget/infomessage"] = { new = function(_, value) return value end }
package.loaded["ui/widget/inputdialog"] = { new = function(_, value)
  value.getInputText = function(self) return self.input end
  value.onShowKeyboard = function() end
  return value
end }
local Config = require("configuration_manager")
local Settings = require("settings_menu")
local Parameters = require("request_parameters")
local configuration = Config.normalize({ text_model = "existing-model", word_sense_model = "existing-sense" })
Config.load = function() return configuration end
local edited
local plugin = {
  editConfigurationValue = function(_, key, literal) edited = { key = key, literal = literal } end,
  saveConfiguration = function(_, value) configuration = Config.normalize(value); return true end,
}
for _, feature in ipairs(Parameters.FEATURES) do
  local model, effort, custom = feature .. "_model", feature .. "_reasoning_effort", feature .. "_parameters_json"
  assert(configuration[effort] == "" and configuration[custom] == "")
  assert(configuration[model] == (feature == "word_sense" and "existing-sense" or ""))
  for _, invalid in ipairs({ false, {}, 12, " \t ", "bad\nmodel" }) do
    assert(Config.normalize({ [model] = invalid })[model] == "")
  end
  local raw = [[
{
  "provider": {"order": ["google"], "allow_fallbacks": false},
  "stop": ["\n"], "metadata": {}
}
]]
  configuration[custom] = raw
  local saved = assert(loadstring(Config.serialize_configuration(configuration)))()
  assert(saved[custom] == raw and saved.text_model == "existing-model" and saved.word_sense_model == "existing-sense")
  local found_model, found_effort = false, false
  for _, item in ipairs(Settings.get_items(plugin)) do
    assert(item.text ~= "Delete custom setting")
    assert(not item.text:find(custom, 1, true), "config-only JSON appeared in settings")
    if item.text:find(Config.CONFIGURATION_LABELS[model] .. ":", 1, true) == 1 then
      item.callback(); assert(edited.key == model and edited.literal == false); found_model = true
    elseif item.text:find(Config.CONFIGURATION_LABELS[effort] .. ":", 1, true) == 1 then
      local choices = item.sub_item_table
      assert(choices[1].text == "Use provider default" and choices[1].checked_func())
      choices[4].callback(); assert(configuration[effort] == "low" and choices[4].checked_func())
      choices[1].callback(); assert(configuration[effort] == "" and choices[1].checked_func())
      found_effort = true
    end
  end
  assert(found_model and found_effort)
  shown = nil
  Settings.edit_configuration_value(plugin, custom, true)
  Settings.edit_new_configuration_literal(plugin, custom)
  assert(shown == nil)
  assert(configuration[custom] == raw)
end
-- Retired keys in an unnormalized config must not reappear as custom settings.
configuration.word_wise_level, configuration.word_wise_model = "Advanced", "old-model"
configuration.additional_parameters = { temperature = 0.2 }
local found_custom = false
for _, item in ipairs(Settings.get_items(plugin)) do
  assert(not item.text:find("word_wise_", 1, true) and item.text ~= "Delete custom setting")
  if item.text:find("Additional parameters:", 1, true) == 1 then found_custom = true end
end
assert(found_custom, "valid custom settings should remain editable")
-- Translation language: blank (missing or invalid) means "use the output language", and stays blank when other
-- settings are saved, so a later change of the output language still applies to translations.
assert(Config.normalize({ output_language = "French" }).translation_language == "")
assert(Config.normalize({ translation_language = "  Italian " }).translation_language == "Italian")
for _, invalid in ipairs({ false, {}, 12, " \t ", "bad\nlanguage", string.rep("x", 61) }) do
  assert(Config.normalize({ output_language = "German", translation_language = invalid }).translation_language == "")
end
configuration = Config.normalize({ output_language = "French" })
assert(Config.get_translation_language() == "French")
for _, item in ipairs(Settings.get_items(plugin)) do
  if item.text == "Show images" then item.callback() end
end
assert(configuration.translation_language == "", "saving another setting froze the fallback language")
configuration.output_language = "Italian"
assert(Config.get_translation_language() == "Italian")
local found_blank
for _, item in ipairs(Settings.get_items(plugin)) do
  if item.text == "Translation language: Same as Output language" then found_blank = true end
end
assert(found_blank, "a blank translation language should say that it follows the output language")
shown = nil
Settings.edit_configuration_value(plugin, "translation_language", false)
assert(shown and shown.description and shown.description:find("Leave blank to use Output language", 1, true))
configuration = Config.normalize({ translation_language = "Italian" })
assert(Config.get_translation_language() == "Italian")
local found_translation
for _, item in ipairs(Settings.get_items(plugin)) do
  if item.text == "Translation language: Italian" then
    item.callback(); assert(edited.key == "translation_language" and edited.literal == false)
    found_translation = true
  end
end
assert(found_translation, "Translation language missing from the settings menu")
print("configuration_settings_spec: upgrade defaults, feature editors, JSON preservation and menu hiding passed")
