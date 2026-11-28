-- Run from the repository root: luajit tests/popup_position_spec.lua
-- The device's screen and the configuration are mocked; context.lua is real.
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path
package.loaded.device = { screen = { getHeight = function() return 800 end, getWidth = function() return 600 end } }
local position = "center"
package.loaded.configuration_manager = { get_popup_position = function() return position end }

local Context = require("context")
local plugin = { ui = { document = { getProps = function() return { title = "Book", authors = "Author" } end } } }
local selection = { selected_text = { text = "word" } }

-- "Centre of the screen" asks the popup to centre itself, for every action.
for _, title in ipairs({ "AI Dictionary", "AI Explain", "AI Simplify" }) do
  assert(Context.build_query_context(plugin, selection, title).viewer_position == "center", title)
end
-- "Near the selection" keeps today's choice (no selection bounds here: below the text).
position = "selection"
assert(Context.build_query_context(plugin, selection, "AI Explain").viewer_position == "bottom")
print("popup_position_spec: centre and near-the-selection positions passed")
