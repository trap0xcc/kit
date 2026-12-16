-- The helpers from TrapAuras' library: quip-rhythm, single-state, player-state, item-info and
-- self-check (mocks only). The quip-rhythm, single-state and player-state tests came with them.
local mock = require("mock")

-- Module `name` in a fresh game; the game too, to set what the module reads.
local function load(name, G)
  G = G or mock.game()
  local ns = mock.kit(G, { "chat", "log", name }, { brand = mock.brand() })
  ns.require("log").on = false
  return ns.require(name), G
end

-- quip-rhythm: about one click in three speaks, never twice in a row, gaps of 2 to 4 clicks.
do
  local R = load('quip-rhythm')
  local seed = 12345
  local function random(a, b)                                  -- a small deterministic generator
    seed = (seed * 1103515245 + 12345) % 2147483648
    local r = seed / 2147483648
    if not a then return r end
    if not b then return 1 + math.floor(r * a) end
    return a + math.floor(r * (b - a + 1))
  end
  local state, says, last, first = {}, 0, nil, nil
  local gaps = {}
  for click = 1, 6000 do
    R.roll(state, ('line\n'):rep(24), random)
    if state.say then
      says = says + 1
      assert(state.index >= 1 and state.index <= 24)
      if last then gaps[click - last] = (gaps[click - last] or 0) + 1 else first = click end
      last = click
    else
      assert(state.index == nil)
    end
  end
  assert(first <= 3, 'the first line should come within three clicks')
  assert(says / 6000 > 0.3 and says / 6000 < 0.37, 'about one click in three, got ' .. says / 6000)
  for gap in pairs(gaps) do assert(gap >= 2 and gap <= 4, 'gap of ' .. gap .. ' clicks') end
  assert(gaps[2] and gaps[3] and gaps[4], 'the gap should vary')
  -- Lines are dealt like a shuffled deck: all 24 before any repeats, none twice in a row.
  local deal, dealt = {}, {}
  for _ = 1, 3000 do
    R.roll(deal, ('line\n'):rep(24), random)
    if deal.say then dealt[#dealt + 1] = deal.index end
  end
  assert(#dealt >= 24 * 10)
  for start = 1, #dealt - 23, 24 do
    local seen, count = {}, 0
    for i = start, start + 23 do
      assert(not seen[dealt[i]], 'a line came back before the others had a turn: ' .. dealt[i])
      seen[dealt[i]], count = true, count + 1
    end
    assert(count == 24)
  end
  for i = 2, #dealt do assert(dealt[i] ~= dealt[i - 1], 'the same line twice in a row') end
  -- The state is the caller's: two auras do not share a rhythm.
  local a, b = {}, {}
  R.roll(a, ('line\n'):rep(5), function(x, y) return y and x or 1 end)
  R.roll(b, ('line\n'):rep(5), function(_, y) return y and (y) or 1 end)
  assert(a.say == true and b.say == false)
end

-- quip-rhythm gap: 1 speaks on every click (seen in the client: it used to skip every other one), a
-- wider gap speaks less often, and 0 never speaks.
do
  local R = load('quip-rhythm')
  local state = {}
  for _, r in ipairs({function(a, b) return b or a end, function(a, b) return b and a or 1 end}) do
    for _ = 1, 6 do
      R.roll(state, 'one\ntwo\nthree', r, 1)
      assert(state.say == true, 'a gap of 1 speaks on every click')
    end
  end
  local function rate(gap)
    local rolled, says = {}, 0
    for _ = 1, 3000 do
      R.roll(rolled, ('line\n'):rep(24), math.random, gap)
      if rolled.say then says = says + 1 end
    end
    return says / 3000
  end
  assert(rate(0) == 0, 'a gap of 0 turns quips off')
  local six = rate(6)
  assert(six < 0.25 and six > 0.1, 'a wider gap speaks less often: ' .. six)
end

-- The quips setting: one per line, trimmed and cut; an empty one never speaks.
do
  local R = load('quip-rhythm')
  local list = R.lines('  first one  \n\n\r\nsecond\n' .. ('x'):rep(300))
  assert(#list == 3 and list[1] == 'first one' and list[2] == 'second' and #list[3] == 110,
    'blank lines go, lines are trimmed and cut')
  assert(#R.lines(nil) == 0 and #R.lines('') == 0 and #R.lines('   \n  ') == 0)
  assert(R.line('one\ntwo', 2) == 'two' and R.line('one', 2) == nil)
  assert(R.line('About %s, I suppose', 1, 'Frost Armor') == 'About Frost Armor, I suppose')
  local state, seen = {}, {}
  for _ = 1, 40 do
    R.roll(state, 'one\ntwo', function(m, hi) return hi and (m == 1 and 1 or m) or 1 end, 1)
    if state.say then seen[state.index] = true end
  end
  assert(seen[1] and seen[2] and not seen[3], 'every line is dealt')
  local fewer = {}
  R.roll(fewer, 'a\nb\nc', function(a, b) return b and a or 1 end, 1)       -- deals line 1; 2 and 3 are left
  R.roll(fewer, 'only', function(a, b) return b and a or 1 end, 1)
  assert(fewer.say and fewer.index == 1, 'the lines changed: a new deck of them')
  for _, empty in ipairs({'', '  \n '}) do
    local quiet = {}
    for _ = 1, 20 do R.roll(quiet, empty, math.random, 1); assert(not quiet.say, 'no lines: never speaks') end
  end
end

-- A quip tied to a scroll by name: `[Name] line`. Said every time for that scroll, never dealt for
-- another, its prefix stripped and every %s replaced. Without `ties` (Cannibalize, bombs) it is a line.
do
  local R = load('quip-rhythm')
  local text = 'one\n[Updog] %s? What\'s %s?\ntwo\nthree'
  local index, said = R.tied(text, 'Updog')
  assert(index == 2 and said == "Updog? What's Updog?", tostring(said))
  index, said = R.tied(text, 'Scroll of UPDOG II')
  assert(index == 2 and said == "Scroll of UPDOG II? What's Scroll of UPDOG II?",
    'a name that contains it, in any case')
  assert(R.tied(text, 'Detect Magic') == nil and R.tied(text, nil) == nil, 'never for another scroll')
  assert(R.tied('one\ntwo', 'Updog') == nil and R.tied('', 'Updog') == nil,
    'deleting the line brings back the ordinary quips')
  assert(R.tied('[Updog]\n[] x\n[Up', 'Updog') == nil, 'a tie needs a name and a line')
  local state, seen = {}, {}
  for _ = 1, 60 do
    R.roll(state, text, function(m, hi) return hi and m or 1 end, 1, true)
    assert(state.say and state.index ~= 2, 'the deck never deals a tied line')
    seen[state.index] = true
  end
  assert(seen[1] and seen[3] and seen[4], 'the others are all dealt, by their own index')
  local plain = {}
  for _ = 1, 60 do
    R.roll(plain, text, function(m, hi) return hi and m or 1 end, 1)
    seen[plain.index] = plain.say and (seen[plain.index] or plain.index == 2) or seen[plain.index]
  end
  assert(seen[2], 'without ties it is an ordinary line')
  local only = {}
  R.roll(only, '[Updog] %s', math.random, 1, true)
  assert(not only.say, 'nothing but tied lines: nothing to deal')
end

-- single-state: a change is marked `changed`, or the game does not redraw the icon; the same fields
-- again change nothing.
do
  local S = load('single-state')
  local all = {}
  assert(S.show(all, {icon = 1}) == true and all[''].show and all[''].changed, 'first show: shown, marked changed')
  all[''].changed = false
  assert(S.show(all, {icon = 1}) == false and not all[''].changed, 'the same again: nothing')
  assert(S.show(all, {icon = 2}) == true and all[''].changed and all[''].icon == 2, 'a field changed: marked')
  all[''].changed = false
  assert(S.hide(all) == true and not all[''].show and all[''].changed, 'hidden: marked')
  all[''].changed = false
  assert(S.hide(all) == false and not all[''].changed, 'hidden again: nothing')
end


-- player-state: in town is resting in an inn or a city, not in the sleeping bag (its Resting buff);
-- a bag unrolled in an inn is still town. The bag's buff following a rest is handed to `restless`.
do
  local P, G = load("player-state")
  local resting, bag, told = false, false, 0
  G.IsResting = function() return resting end
  G.AuraUtil = { FindAuraByName = function(name) if name == "Resting" and bag then return name end end }
  P.restless = function() told = told + 1 end
  assert(P.inTown() == false)
  -- the bag: rested first, its buff half a second later (as seen in the client)
  resting = true; assert(P.inTown() == true, "rested: town, for now")
  G.now = 0.5; bag = true; assert(P.inTown() == false, "the buff followed: it was the bag, in the wild")
  assert(told == 1, "whatever asked is told to look again")
  G.now = 30; assert(P.inTown() == false, "and it stays so")
  resting, bag = false, false; assert(not P.inTown())
  -- an inn: town at once, and still when a bag is unrolled there later
  G.now = 40; resting = true; assert(P.inTown() == true, "an inn")
  G.now = 59; assert(P.inTown() == true, "still the inn, looked at again")
  G.now = 60; bag = true; assert(P.inTown() == true, "the bag in an inn: still town")
end

-- player-state: a buff that does not stack has one stack (the game may say 0), none without it;
-- C_UnitAuras by name when the client has it; a secret count reads as one.
do
  local P, G = load("player-state")
  local count
  G.AuraUtil = { FindAuraByName = function(name) if count then return name, 1, count end end }
  assert(P.buffStacks("Well-Rested") == nil)
  count = 0; assert(P.buffStacks("Well-Rested") == 1)
  count = 2; assert(P.buffStacks("Well-Rested") == 2)
  local aura
  G.AuraUtil = { FindAuraByName = function() error("AuraUtil.lua:28: attempt to call a nil value") end }
  G.C_UnitAuras = { GetAuraDataBySpellName = function(unit, name, filter)
    if unit == "player" and filter == "HELPFUL" and name == "Well-Rested" then return aura end
  end }
  assert(P.buffStacks("Well-Rested") == nil and P.hasBuff("Well-Rested") == false)
  aura = { applications = 0 }
  assert(P.buffStacks("Well-Rested") == 1 and P.hasBuff("Well-Rested") == true)
  aura = { applications = 3 }; assert(P.buffStacks("Well-Rested") == 3)
  G.issecretvalue = function(v) return v == 3 end
  assert(P.buffStacks("Well-Rested") == 1, "a secret count is not read: one")
end

-- player-state: a buff is running out with `early()` percent of its duration left, not before; never one that
-- does not end, a secret time, or with early at 0. Until then one timer waits for the line and calls `crossed`,
-- the latest per buff only.
do
  local P, G = load("player-state")
  local timers, crossed, percent = {}, 0, 3
  G.C_Timer = { After = function(delay, fn) timers[#timers + 1] = { at = G.now + delay, fn = fn } end }
  P.early = function() return percent end
  P.crossed = function() crossed = crossed + 1 end
  local auras = {}
  G.C_UnitAuras = { GetPlayerAuraBySpellID = function(id) return auras[id] end,
    GetAuraDataBySpellName = function(_, name) return auras[name] end }
  assert(P.runningOut(1459) == false and #timers == 0, "no buff: not running out, no timer")
  auras[1459] = { duration = 1800, expirationTime = 1800 }
  G.now = 1700
  assert(P.runningOut(1459) == false and #timers == 1 and timers[1].at > 1746 and timers[1].at < 1747,
    "up with 100 s left: not yet, a timer for 54 s before the end")
  assert(P.runningOut(1459) == false and #timers == 1, "asked again: the same timer")
  G.now = 1745; assert(P.runningOut(1459) == false, "just before the line")
  G.now = 1746; assert(P.runningOut(1459) == true, "on the line")
  G.now = 1800; assert(P.runningOut(1459) == true)
  -- a refresh moves the line, and the old timer says nothing
  G.now = 1700
  local first = timers[1]
  auras[1459] = { duration = 1800, expirationTime = 3500 }
  assert(P.runningOut(1459) == false and #timers == 2)
  G.now = first.at; first.fn()
  assert(crossed == 0, "the timer of a refreshed buff stays quiet")
  G.now = timers[2].at; timers[2].fn()
  assert(crossed == 1 and P.runningOut(1459) == true, "the latest timer calls `crossed`")
  -- by name, the same
  auras["Inner Fire"] = { duration = 600, expirationTime = G.now + 10 }
  assert(P.runningOut("Inner Fire") == true, "by name: 10 s of 600 is under 3%")
  -- never: a buff that does not end, a secret time, early at 0 or not given
  auras["Trueshot Aura"] = { duration = 0, expirationTime = 0 }
  assert(P.runningOut("Trueshot Aura") == false, "a buff with no duration never runs out")
  local hidden = {}
  auras["Thorns"] = { duration = hidden, expirationTime = G.now + 1 }
  G.issecretvalue = function(v) return v == hidden end
  assert(P.runningOut("Thorns") == false, "a secret duration is never compared")
  auras["Thorns"] = { duration = 600, expirationTime = hidden }
  assert(P.runningOut("Thorns") == false, "nor a secret end")
  percent = 0
  assert(P.runningOut("Inner Fire") == false, "at 0 only a missing buff counts")
  percent = 50
  auras["Thorns"] = { duration = 600, expirationTime = G.now + 300 }
  assert(P.runningOut("Thorns") == true, "the share is early(): half of it left at 50")
  P.early = nil
  assert(P.runningOut("Thorns") == false, "no `early`: never")
end

-- player-state: an item is ready with no cooldown or one not started; a secret name matches nothing;
-- a secret cooldown reads as none; a weapon's kind; the scan tooltip is the project's.
do
  local P, G = load("player-state")
  local cd = { 0, 0 }
  G.C_Container = { GetItemCooldown = function() return cd[1], cd[2] end }
  assert(P.itemReady(1) == true)
  cd = { 0, 30 }; assert(P.itemReady(1) == true, "not started: ready")
  cd = { 100, 30 }; assert(P.itemReady(1) == false, "running: not ready")
  local hidden = "Resting"
  G.issecretvalue = function(v) return v == hidden or v == 1234 end
  G.UnitAura = function(_, i) if i == 1 then return hidden end end
  assert(P.hasBuff("Resting") == false, "a secret name is never compared")
  G.C_Container = { GetItemCooldown = function() return 1234, 30 end }
  local s, d = P.itemCooldown(1)
  assert(s == 0 and d == 0, "a secret cooldown reads as none")
  G.C_Container = { GetItemCooldown = function() return { startTime = 5, duration = 30 } end }
  s, d = P.itemCooldown(1)
  assert(s == 5 and d == 30, "the answer as a table")
  local class, subclass = 2, 7
  G.GetInventoryItemID = function() return 99 end
  G.C_Item = { GetItemInfoInstant = function() return 99, "Weapon", "Maces", nil, nil, class, subclass end }
  assert(P.weaponKind(16) == "sword")
  subclass = 4; assert(P.weaponKind(16) == "Maces", "another weapon: the game's own name for it")
  class = 4; assert(P.weaponKind(16) == nil, "not a weapon (a shield)")
  G.GetWeaponEnchantInfo = function() return nil end
  assert(P.weaponEnchant() == false)
  local quiet = function() end
  G.KitScanTip = { SetOwner = quiet, ClearLines = quiet, SetInventoryItem = quiet, NumLines = function() return 1 end }
  G.KitScanTipTextLeft1 = { GetText = function() return "Brilliant Wizard Oil" end }
  assert(P.slotHasLine(16, "Wizard Oil") == true, "the project's scan tooltip, read")
  hidden = "Brilliant Wizard Oil"
  assert(P.slotHasLine(16, "Wizard Oil") == false, "a secret tooltip line is never read")
end

-- item-info: the game's icon, else the fallback while the item loads (and it is asked to).
do
  local I, G = load("item-info")
  local asked = 0
  G.C_Item = { GetItemIconByID = function(id) return id == 1 and 123 or 134400 end,
    RequestLoadItemDataByID = function() asked = asked + 1 end, GetItemNameByID = function() return "Thing" end }
  assert(I.icon(1, 5) == 123 and I.icon(2, 5) == 5 and asked == 1 and I.name(1) == "Thing")
end

-- self-check: the project, the game, and what is missing.
do
  local C, G = load("self-check")
  G.GetBuildInfo = function() return "1.60.1", "71346" end
  G.C_Here = { There = function() end }
  C.apis = { "C_Here.There", "C_Gone.Away" }
  C.about = function() return ", more" end
  C.install()
  G.press(G.KitSelfCheck)
  assert(G.printed[1] == "|cff69ccf0Kit:|r Kit develop, game 1.60.1 (71346), more", G.printed[1])
  assert(G.printed[2] == "|cff69ccf0Kit:|r Missing: C_Gone.Away")
end
