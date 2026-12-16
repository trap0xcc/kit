-- settings: the layers, profiles, lending a profile, what an installer hands over (mocks only).
local mock = require("mock")

-- A game with the settings attached to `saved`, playing `name` ("Test Player" by default).
local function game(saved, list, brand, given)
  local G = mock.game()
  local ns = mock.kit(G, { "chat", "log", "settings" },
    { brand = mock.brand(brand), ["setting-list"] = mock.settingList(list) })
  ns.require("log").on = false
  local settings = ns.require("settings")
  settings.attach(saved or {}, given)
  G.fire("PLAYER_ENTERING_WORLD")
  return settings, G
end

-- Defaults, then each layer over the one under it: account, character, profile.
do
  local S = game()
  local value, from, why = S.get("look.scale")
  assert(value == 1 and from == "default" and why == "your level")
  S.set("look.scale", 1.5, "account")
  assert(select(2, S.get("look.scale")) == "account")
  S.set("look.scale", 1.6, "character")
  S.set("look.scale", 1.7, "profile")
  value, from = S.get("look.scale")
  assert(value == 1.7 and from == "profile" and S.profile() == "Default")
  assert(S.stored("look.scale", "character") == 1.6 and S.under("look.scale", "profile") == 1.6)
  assert(S.under("look.scale", "character") == 1.5 and select(2, S.under("look.scale", "account")) == "default")
  S.clear("look.scale", "profile")
  assert(S.get("look.scale") == 1.6)
  assert(not pcall(S.set, "no.such", 1, "account"), "an unknown key")
end

-- A watcher hears every change; generation moves on with each; setMany is one change.
do
  local S = game()
  local heard, before = 0, S.generation
  S.watch("t", function() heard = heard + 1 end)
  S.setMany({ { "look.scale", 2 }, { "general.on", false } }, "character")
  assert(heard == 1 and S.generation == before + 1 and S.get("general.on") == false)
  S.watch("t", function() heard = heard + 10 end)
  S.clear("general.on", "character")
  assert(heard == 11, "a watcher registered again under its name is replaced")
end

-- A profile's defaults: the shipped Quiet sets nothing, yet its default differs; what is set wins.
do
  local S = game()
  S.use("Quiet")
  local value, from, why = S.get("general.mode")
  assert(value == "Quiet" and from == "default" and why == "the Quiet profile's")
  assert(S.under("general.mode", "profile", "Default") == "Normal", "another profile's default")
  S.set("general.mode", "Normal", "character")
  assert(S.get("general.mode") == "Normal")
end

-- Profiles: shipped first, then the player's by name; a shipped one is only emptied.
do
  local S = game()
  S.create("Zed")
  S.create("Alpha")
  local names = S.profiles()
  assert(table.concat(names, ",") == "Default,Quiet,Alpha,Zed")
  S.use("Zed")
  S.set("look.scale", 0.9, "profile")
  S.remove("Zed")
  assert(S.profile() == "Default" and S.get("look.scale") == 1, "a character still on a deleted profile")
  S.use("Quiet")
  S.set("look.scale", 0.8, "profile")
  S.remove("Quiet")
  assert(S.shipped("Quiet") and S.profile() == "Quiet" and S.get("look.scale") == 1)
end

-- Reset takes the values, not the profile; forget takes the character.
do
  local saved = {}
  local S = game(saved)
  S.use("Quiet")
  S.set("look.scale", 1.1, "character")
  S.set("look.scale", 1.3, "account")
  S.reset("character")
  assert(S.profile() == "Quiet" and S.get("look.scale") == 1.3)
  S.reset("account")
  assert(select(2, S.get("look.scale")) == "default")
  S.set("look.scale", 1.1, "character", "Other One")
  assert(table.concat(S.characters(), ",") == "Other One,Test Player")
  S.forget("Other One")
  assert(table.concat(S.characters(), ",") == "Test Player" and saved.characters["Other One"] == nil)
end

-- Lending: a profile for a while, on top of any lent; each gives way when its time is up.
do
  local S, G = game()
  local timers = {}
  G.C_Timer.After = function(delay, fn) timers[#timers + 1] = { delay, fn } end
  assert(not S.lend("Default", 5), "the profile in use")
  assert(S.lend("Quiet", 10) and S.profile() == "Quiet" and timers[1][1] == 600)
  S.create("Short")
  S.lend("Short", 2)
  local lent, base = S.lent()
  assert(lent[1][1] == "Short" and lent[2][1] == "Quiet" and base == "Default")
  G.now = 121
  S.expire()
  assert(S.profile() == "Quiet" and G.printed[#G.printed]:find("back to the profile Quiet", 1, true))
  G.now = 601
  S.expire()
  assert(S.profile() == "Default" and S.lent() == nil)
  -- One lent for longer drops those under it that would end sooner; picking one for good, all.
  S.lend("Quiet", 1)
  S.lend("Short", 5)
  assert(#S.lent() == 1)
  S.use("Quiet")
  assert(S.lent() == nil and S.profile() == "Quiet")
  assert(S.duration(0.1) == "6 seconds" and S.duration(2.5) == "2 minutes 30 seconds" and S.duration(1) == "1 minute")
end

-- A loan outlasts a reload: back at once when its time is up.
do
  local saved = {}
  local S, G = game(saved)
  G.C_Timer.After = function() end
  S.lend("Quiet", 1)
  local S2, G2 = game(saved)
  assert(S2.profile() == "Quiet" and #S2.lent() == 1, "the loan lost in a reload")
  G2.now = 61
  S2.expire()
  assert(S2.profile() == "Default" and S.profile() == "Default", "one saved table, seen from both")
end

-- Arriving: a welcome once per account, and a line when the version changed.
do
  local saved = {}
  local _, G = game(saved, nil, { welcome = "hi", version = "v1.0.0" })
  assert(G.printed[1] == "|cff69ccf0Kit:|r hi" and #G.printed == 1)
  local _, G2 = game(saved, nil, { welcome = "hi", version = "v1.1.0", releases = "example.org" })
  assert(#G2.printed == 1 and G2.printed[1]:find("updated to v1.1.0 (from v1.0.0); what is new: example.org", 1, true))
  local _, G3 = game(saved, nil, { welcome = "hi", version = "develop" })
  assert(#G3.printed == 0 and saved.version == "v1.1.0")
end

-- A project without a welcome line has the flag to use as it likes: it stays false until noted.
do
  local saved = {}
  local S, G = game(saved)
  assert(#G.printed == 0 and S.welcomed() == false and saved.welcomed == nil)
  assert(S.welcomed(true) == true and saved.welcomed == true)
  local S2 = game(saved)
  assert(S2.welcomed() == true, "kept in the saved data")
  local S3 = game({}, nil, { welcome = "hi" })
  assert(S3.welcomed() == true, "the welcome line notes it")
  assert(S.welcomed(nil) == true and saved.welcomed == true, "nil only reads")
  assert(S.welcomed(false) == false and saved.welcomed == nil, "false clears it")
  S.welcomed(true)
  S.apply({ id = 1, account = { look = { scale = 1.2 } } })
  assert(S.welcomed() == true and saved.welcomed == true, "an apply without a reset leaves it")
  S.apply({ id = 2, reset = true })
  assert(S.welcomed() == false and saved.welcomed == nil, "a reset clears it")
end

-- No profiles on the list: two layers, and nothing about profiles.
do
  local list = { notes = {}, { key = "a.b", section = "A", group = "A", name = "B", type = "toggle", desc = "B.",
    default = function(who) return who.profile == nil end } }
  local S = game(nil, list)
  assert(#S.layers == 2 and S.profile() == nil and #S.profiles() == 0 and S.get("a.b") == true)
  S.set("a.b", false, "character")
  assert(S.get("a.b") == false)
end

-- The project's own `who` fields, when they change, and its relearn events.
do
  local rank = 1
  local list = { notes = {}, relearnOn = { "SKILL_LINES_CHANGED" },
    who = function(w) w.rank = rank end,
    same = function(a, b) return a.rank == b.rank end,
    { key = "a.b", section = "A", group = "A", name = "B", type = "number", min = 0, max = 9, desc = "B.",
      default = function(who) return who.rank end } }
  local S, G = game(nil, list)
  local heard = 0
  S.watch("t", function() heard = heard + 1 end)
  G.fire("SKILL_LINES_CHANGED")
  assert(heard == 0, "nothing changed")
  rank = 2
  G.fire("SKILL_LINES_CHANGED")
  assert(heard == 1 and S.get("a.b") == 2)
end

-- A level-up event gives the new level, which counts while the game still answers the old one.
do
  local list = { notes = {}, { key = "a.b", section = "A", group = "A", name = "B", type = "number", min = 0, max = 99,
    desc = "B.", default = function(who) return who.level end } }
  local S, G = game(nil, list)
  local heard = 0
  S.watch("t", function() heard = heard + 1 end)
  assert(S.get("a.b") == 40)
  G.fire("PLAYER_LEVEL_UP", 41)
  assert(S.get("a.b") == 41 and heard == 1, "the event's level, UnitLevel still saying 40")
  G.fire("PLAYER_LEVEL_UP")
  assert(heard == 2 and S.get("a.b") == 40, "no level given: what the game answers")
end

-- An installer's settings: once per id, known keys only, a reset first when asked.
do
  local saved = {}
  local S = game(saved, nil, nil, { id = 1, account = { look = { scale = 1.4 }, junk = 1 },
    characters = { ["Test Player"] = { profile = "Quiet", general = { on = false } } },
    profiles = { Quiet = { general = { mode = "Normal" } } }, window = { x = 3 } })
  assert(S.get("look.scale") == 1.4 and saved.account.junk == nil and S.profile() == "Quiet")
  assert(S.get("general.on") == false and S.get("general.mode") == "Normal" and S.place("window").x == 3)
  S.set("look.scale", 1.9, "account")
  S.apply({ id = 1, account = { look = { scale = 1.4 } } })
  assert(S.get("look.scale") == 1.9, "applied twice")
  S.apply({ id = 2, reset = true })
  assert(select(2, S.get("look.scale")) == "default")
end

-- A project's `migrate` brings each layer kept in an older shape up to date, once, before an installer's.
do
  local list = { profiles = { "Default" }, notes = {}, { key = "look.scale", section = "Look", group = "Size",
    name = "Scale", type = "number", min = 0, max = 9, desc = "Size.", default = function() return 1 end } }
  local seen = {}
  list.migrate = function(t, S)
    seen[#seen + 1] = t
    assert(S.who().level == 40, "the settings are given")
    if t.size then t.look, t.size = { scale = t.size }, nil end
  end
  local saved = { account = { size = 3 }, characters = { ["Test Player"] = { size = 4 }, Other = "junk" },
    profiles = { Default = { size = 5 } } }
  local S = game(saved, list, nil, { id = 1, account = { look = { scale = 6 } } })
  assert(#seen == 3 and saved.characters["Test Player"].look.scale == 4 and saved.profiles.Default.look.scale == 5)
  assert(S.stored("look.scale", "account") == 6, "then the installer's")
end

-- Profiles the project no longer ships fold into the one that took their place: the choice of it, loans, and
-- what was set (a value the new one sets itself wins; of two folded in, the first listed).
do
  local list = { profiles = { "Default", "Quiet" }, renamed = { { "Old", "Default" }, { "Older", "Default" } },
    notes = {} }
  list[1] = { key = "look.scale", section = "Look", group = "Size", name = "Scale", type = "number", min = 0,
    max = 9, desc = "Size.", default = function() return 1 end }
  list[2] = { key = "look.tint", section = "Look", group = "Size", name = "Tint", type = "number", min = 0,
    max = 9, desc = "Tint.", default = function() return 1 end }
  local saved = { profiles = { Default = { look = { scale = 2 } }, Old = { look = { scale = 3, tint = 4 } },
      Older = { look = { scale = 5, tint = 6 } }, Quiet = {} },
    characters = { ["Test Player"] = { profile = "Older" }, Other = { profile = "Quiet" } },
    borrowed = { Other = { base = "Old", stack = { { "Older", 99 }, { "Quiet", 99 } } } } }
  local S = game(saved, list)
  assert(saved.profiles.Old == nil and saved.profiles.Older == nil)
  assert(S.profile() == "Default" and S.stored("look.scale", "profile") == 2 and S.stored("look.tint", "profile") == 4)
  assert(saved.borrowed.Other.base == "Default" and saved.borrowed.Other.stack[1][1] == "Default")
  assert(saved.characters.Other.profile == "Quiet" and saved.borrowed.Other.stack[2][1] == "Quiet")
  local S2 = game(saved, list)
  assert(S2.stored("look.tint", "profile") == 4 and S2.profile() == "Default", "again: nothing more to move")
end

-- A setting's `with` writes others beside it, in the same layer: two ways to say one number.
do
  local list = { notes = {} }
  list[1] = { key = "t.hours", section = "T", group = "T", name = "Hours", type = "number", min = 0, max = 9,
    desc = "Hours.", default = function() return 2 end,
    with = function() return { { "t.items", -1 } } end }
  list[2] = { key = "t.items", section = "T", group = "T", name = "Items", type = "number", min = -1, max = 9,
    desc = "Items.", default = function() return -1 end,
    with = function(n) if n >= 0 then return { { "t.hours" } } end end }
  local S = game(nil, list)
  S.set("t.hours", 5, "account")
  S.set("t.items", 7, "character")
  S.set("t.hours", 3, "character")
  assert(S.get("t.hours") == 3 and S.get("t.items") == -1, "hours set: items unset in the same layer")
  S.set("t.items", 4, "character")
  assert(S.stored("t.hours", "character") == nil and S.get("t.hours") == 5, "items set: the hours of the layer go")
  S.set("t.items", -1, "character")
  assert(S.stored("t.items", "character") == -1)
  S.setMany({ { "t.hours", 1 } }, "account")
  assert(S.stored("t.items", "account") == -1, "setMany too")
end

-- Places: a table of its own in the saved data.
do
  local saved = {}
  local S = game(saved)
  S.place("panel").x = 5
  assert(saved.panel.x == 5 and S.place("panel").x == 5)
end
