-- events: one handler per event, given the event's arguments.
local mock = require("mock")

local G = mock.game()
local events = mock.kit(G, { "events" }).require("events")

local heard
events.on("PLAYER_LOGIN", function(...) heard = { ... } end)
G.fire("PLAYER_LOGIN", 1, "two")
assert(heard[1] == 1 and heard[2] == "two")
assert(not pcall(events.on, "PLAYER_LOGIN", function() end), "a second handler")

-- Stopped: nothing more is heard.
heard = nil
events.stop()
G.fire("PLAYER_LOGIN", 2)
assert(heard == nil, "heard after stopping")
