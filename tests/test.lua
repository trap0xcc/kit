-- The test entry point (make test): each file asserts, and the first failure stops the run.
package.path = "tests/?.lua;" .. package.path

local files = { "strip", "shim", "panel", "chat", "events", "settings", "settings-window", "helpers" }

for _, name in ipairs(files) do
  require("test-" .. name)
end

print("ok")
