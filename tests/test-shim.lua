-- addon/shim.lua: modules registered by name, each started once, on its first require.
local ns = {}
assert(loadfile("addon/shim.lua"))("Kit", ns)

local started = 0
ns.module({ name = "a", dependencies = {}, init = function() started = started + 1; return { n = 1 } end })
ns.module({ name = "b", dependencies = { "a" }, init = function(require) return { a = require("a") } end })

assert(started == 0, "started before it was asked for")
assert(ns.require("b").a.n == 1 and ns.require("a") == ns.require("b").a)
assert(started == 1, "started twice")
assert(not pcall(ns.require, "c"), "an unknown module")
assert(not pcall(ns.module, { name = "a", init = function() end }), "a second module of one name")

ns.module({ name = "x", init = function(require) return require("y") end })
ns.module({ name = "y", init = function(require) return require("x") end })
assert(not pcall(ns.require, "x"), "a cycle")
