-- Run from the repository root: luajit tests/translate_action_spec.lua
-- KOReader modules and the plugin's query entry point are mocked; actions.lua is real.
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path

local errors = {}
package.loaded.device = { hasClipboard = function() return true end }
package.loaded.gettext = function(text) return text end
package.loaded.logger = { err = function(err) errors[#errors + 1] = err end }
local language = "Italian"
package.loaded.configuration_manager = { get_translation_language = function() return language end }

local Actions = require("actions")
local call, dialog = nil, {}
local plugin = {
  Query = function(_, rhi, title, preface, query)
    call = { rhi = rhi, title = title, preface = preface, query = query }
  end,
  ui = { highlight = { addToHighlightDialog = function(_, id, builder) dialog[id] = builder end } },
}

-- The prompt asks for the configured language and carries the book and selection placeholders.
Actions.translate(plugin, "rhi")
assert(call.title == "AI Translate" and call.preface == false and call.rhi == "rhi")
for _, piece in ipairs({ "Italian", "{selection}", "{context}", "{title}", "{author}", "{chapter}" }) do
  assert(call.query:find(piece, 1, true), piece)
end
-- Dialogue keeps its quotation marks: only quotes wrapping the whole answer are unwanted.
assert(not call.query:find("no quotation marks", 1, true))
assert(call.query:find("keep the quotation marks that are part of the text", 1, true))

-- The language is read at query time: a change in the settings applies to the next translation.
language = "Japanese"
Actions.translate(plugin, "rhi")
assert(call.query:find("Japanese", 1, true) and not call.query:find("Italian", 1, true))

-- The button sits in the selection menu after the three existing actions.
Actions.register(plugin)
assert(dialog.aidictionary_1 and dialog.aidictionary_2 and dialog.aidictionary_3)
local button = dialog.aidictionary_4("rhi")
assert(button.text == "AI Translate" and button.enabled == true)
call = nil
button.callback()
assert(call and call.title == "AI Translate")
assert(#errors == 0, errors[1])
print("translate_action_spec: prompt language, placeholders and button passed")
