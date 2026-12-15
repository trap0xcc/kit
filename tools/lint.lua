-- Lint as a review site would (make lint): luacheck over lib/ and addon/ as they ship (the debug
-- blocks taken out, as a project's release build does), then over tools/ and tests/. The stripped copy goes
-- under /tmp, never in the tree.
local lfs = require("lfs")
local list = dofile("tools/lint-globals.lua")
local strip = dofile("tools/strip.lua")

local function quote(s) return "'" .. s:gsub("'", "'\\''") .. "'" end

local function run(cmd)
  local ok = os.execute(cmd)
  return ok == 0 or ok == true
end

local out = os.tmpname()
os.remove(out)
assert(lfs.mkdir(out))

-- The Lua files in `dir`, none when it is not there (yet).
local function files(dir)
  local names = {}

  if lfs.attributes(dir) then
    for name in lfs.dir(dir) do
      if name:match("%.lua$") then names[#names + 1] = name end
    end
  end

  return names
end

for _, dir in ipairs({ "lib", "addon" }) do
  assert(lfs.mkdir(out .. "/" .. dir))

  for _, file in ipairs(files(dir)) do
    local f = assert(io.open(dir .. "/" .. file))
    local text = strip(f:read("*a"))
    f:close()
    f = assert(io.open(out .. "/" .. dir .. "/" .. file, "w"))
    f:write(text)
    f:close()
  end
end

local failed = false

-- The shipped code, with the game's globals. Lines up to 140 columns: the trap UI bundle was
-- written to that width.
local lib = "luacheck --no-color --std lua51 --max-line-length 140"
  .. (#list.globals > 0 and (" --globals " .. table.concat(list.globals, " ")) or "")
  .. (#list.read > 0 and (" --read-globals " .. table.concat(list.read, " ")) or "")
  .. " -- " .. quote(out)
failed = not run(lib) or failed

-- The tooling and tests run in the container's Lua, not the game.
failed = not run("luacheck --no-color --std lua51 --max-line-length 120 --globals arg -- tools tests") or failed

os.execute("rm -rf " .. quote(out))
if failed then os.exit(1) end
