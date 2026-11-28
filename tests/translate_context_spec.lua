-- Run from the repository root: luajit tests/translate_context_spec.lua
-- Only the device's screen is mocked; context.lua and string_cleanup.lua are real.
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path
package.loaded.device = { screen = { getHeight = function() return 800 end, getWidth = function() return 600 end } }

local Context = require("context")
local plugin = { ui = { document = { getProps = function() return { title = "Book", authors = "Author" } end } } }
local function selection_sent(text, dialog_title)
  return Context.build_query_context(plugin, { selected_text = { text = text } }, dialog_title).replacements["{selection}"]
end

-- AI Translate keeps a page-long selection whole; the other actions keep their 2000-byte limit.
local page = string.rep("word ", 1000)
assert(#selection_sent(page, "AI Translate") == #page, "AI Translate cut a 5000-byte selection")
assert(#selection_sent(page, "AI Simplify") == 2000)

-- A cut never splits a multi-byte character: 1000 three-byte characters cut at 2000 bytes keep 666 whole ones.
local euros = string.rep("\226\130\172", 1000) -- U+20AC, 3 bytes in UTF-8
assert(selection_sent(euros, "AI Simplify") == string.rep("\226\130\172", 666), "a character was split by the cut")
print("translate_context_spec: Translate selection limit and character-safe cuts passed")
