-- Run from the repository root: luajit tests/query_template_spec.lua
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path

local QueryTemplate = require("query_template")

-- Replacement values are inserted literally: a "%" in the book's text is kept and "%2" does not stop the query.
local text = "a 50% rise, 3%-5%, footnote %2"
assert(QueryTemplate.resolve("Translate '{selection}' from '{title}'", { ["{selection}"] = text, ["{title}"] = "100% Book" })
  == "Translate 'a 50% rise, 3%-5%, footnote %2' from '100% Book'")
assert(QueryTemplate.resolve("{title}, then {title}", { ["{title}"] = "X" }) == "X, then X")
print("query_template_spec: literal replacement values passed")
