local QueryTemplate = {}

-- Fills a prompt's placeholders ("{title}", "{selection}"...). The values come from the book and are inserted
-- literally: as a plain gsub replacement string, "%" would be dropped and "%2" would raise an error.
function QueryTemplate.resolve(query, replacements)
  local resolved_query = query
  for key, value in pairs(replacements) do
    resolved_query = resolved_query:gsub(key, function() return value end)
  end
  return resolved_query
end

return QueryTemplate
