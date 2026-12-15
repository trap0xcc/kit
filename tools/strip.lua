-- The text of a Lua file as it ships: every line from a `--@debug@` line to the next
-- `--@end-debug@` line taken out, those two included. A project's release build does the same.
return function(text)
  local out, skipping = {}, false

  for line in (text .. "\n"):gmatch("(.-)\n") do
    local mark = line:match("^%s*%-%-@(.-)@%s*$")

    if mark == "debug" then
      skipping = true
    elseif mark == "end-debug" then
      skipping = false
    elseif not skipping then
      out[#out + 1] = line
    end
  end

  return table.concat(out, "\n")
end
