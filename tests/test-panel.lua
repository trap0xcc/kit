-- panel and rounded-panel (mocks only: nothing here shows what the client draws).
local mock = require("mock")

local G = mock.game()
local ns = mock.kit(G, { "rounded-panel", "panel" })
local rounded, panel = ns.require("rounded-panel"), ns.require("panel")

-- Seven pieces, made once.
local f = G.CreateFrame("Frame")
local pieces = rounded.dress(f, 0, 0, 0, 1, 6)
assert(#pieces == 7 and rounded.dress(f, 1, 1, 1, 1, 4) == pieces, "dressed twice")

-- A base panel: hidden until it has something to show, in HIGH unless told.
local strata = {}
local p = G.CreateFrame("Frame")
p.SetFrameStrata = function(_, s) strata[#strata + 1] = s end
panel.base(p, 200)
panel.base(G.CreateFrame("Frame"), 200, "MEDIUM")
assert(not p:IsShown() and strata[1] == "HIGH")

-- Rows: made once each, sorted by name then id, the last ones last; extras hidden.
p.rows = {}
local made = 0
local function row(i)
  local line, new = panel.row(p, i, "Button", 200, 16, function() end)
  if new then made = made + 1 end
  return line
end
local list = { { id = 3, name = "b" }, { id = 2, name = "a" }, { id = 1, name = "a" },
  { id = 4, name = "z", late = true }, { id = 5, name = "c" } }
panel.sort(list, function(e) return e.late end)
assert(list[1].id == 1 and list[2].id == 2 and list[3].id == 3 and list[4].id == 5 and list[5].id == 4)
local filled = 0
panel.show(p, list, row, function() filled = filled + 1 end)
assert(made == 5 and filled == 5 and p.rows[5]:IsShown())
panel.show(p, { list[1] }, row, function() end)
assert(made == 5 and p.rows[1]:IsShown() and not p.rows[2]:IsShown(), "a row left over")
