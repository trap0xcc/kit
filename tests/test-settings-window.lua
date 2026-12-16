-- settings-window: the window, its pick list, the time slider and the minimap button (mocks only:
-- this shows each kind of setting is drawn and each click does what it says, not how it looks).
local mock = require("mock")

-- A setting of every kind, in two areas, one of them hidden.
local function every()
  local function const(v) return function() return v end end
  local list = { profiles = { "Default", "Quiet" }, notes = { Main = "A note." },
    areas = { Mage = "Classes", Rogue = "Classes" }, areaOrder = { "Classes" },
    mine = function(name, area, who) return area ~= "Classes" or name:upper() == who.class end,
    footers = { Main = { text = function() return "More:" end, links = function() return { "Mage" } end } } }
  local function add(entry) list[#list + 1] = entry end
  add({ key = "a.on", section = "General", group = "Main", name = "On", type = "toggle", default = const(true),
    desc = "x" })
  add({ key = "a.n", section = "General", group = "Main", name = "N", type = "number", min = 1, max = 9,
    default = const(3), desc = "x" })
  add({ key = "a.t", section = "General", group = "Main", name = "T", type = "text", default = const("hi"),
    desc = "x" })
  add({ key = "a.lines", section = "General", group = "Main", name = "Lines", type = "text", lines = true,
    default = const("one\ntwo"), desc = "x" })
  add({ key = "a.wrap", section = "General", group = "Main", name = "Wrap", type = "text", wrap = 3,
    default = const("long"), desc = "x" })
  add({ key = "a.th", section = "General", group = "Main", name = "Th", type = "number", min = -1, max = 99,
    default = const(-1), desc = "x",
    derive = function(value) if value < 0 then return 42, "worked out" end end })
  add({ key = "a.pick", section = "General", group = "Main", name = "Pick", type = "choice", values = { "A", "B" },
    default = const("A"), desc = "x" })
  add({ key = "a.list", section = "General", group = "Main", name = "List", type = "list", size = 2,
    choices = function() return { "X", "Y" } end, default = const({}), desc = "x" })
  add({ key = "a.many", section = "General", group = "Main", name = "Many", type = "choices",
    choices = function() return { "X", "Y", "Z" } end, default = const({ "X" }), desc = "x" })
  add({ key = "a.cols", grid = "a.rows", section = "Place", group = "Size", name = "Size", type = "number", min = 1,
    max = 4, default = const(2), desc = "x", effective = function() return 3, 1 end })
  add({ key = "a.rows", inGrid = true, section = "Place", group = "Size", name = "Rows", type = "number", min = 1,
    max = 3, default = const(1), desc = "x" })
  add({ key = "a.x", pad = "a.y", section = "Place", group = "Where", name = "Where", type = "number", min = -900,
    max = 900, default = const(0), desc = "x",
    preview = function(get) return { { x = get("a.x"), y = get("a.y"), w = 100, h = 20 },
      { x = 0, y = 0, w = 10, h = 10, bound = true } } end })
  add({ key = "a.y", inGrid = true, section = "Place", group = "Where", name = "Up", type = "number", min = -600,
    max = 600, default = const(0), desc = "x" })
  add({ key = "a.places", section = "Place", group = "Slots", name = "Slots", type = "list", places = "Slot",
    size = 3, order = function() return { "A", "B", "None" }, 2 end, default = const({}),
    effective = function() return { "A", "None", "B" } end, put = function() end, desc = "x" })
  add({ key = "m.on", section = "Mage", group = "Mage", name = "M", type = "toggle", default = const(true),
    desc = "x" })
  add({ key = "r.on", section = "Rogue", group = "Rogue", name = "R", type = "toggle", default = const(true),
    desc = "x" })
  add({ key = "h.on", section = "Hidden", group = "Hidden", name = "H", type = "toggle", default = const(true),
    desc = "x", hidden = true })
  return list
end

local function game(list, brand)
  local G = mock.game()
  local ns = mock.kit(G, { "chat", "log", "settings", "rounded-panel", "panel", "settings-window" },
    { brand = mock.brand(brand), ["setting-list"] = mock.settingList(list or every()) })
  ns.require("log").on = false
  local settings = ns.require("settings")
  settings.attach({})
  G.fire("PLAYER_ENTERING_WORLD")
  return G, settings, ns.require("settings-window")
end

-- The sections: none under an area first, then each area's, this character's own first; hidden
-- settings and a section of only those left out.
do
  local _, _, window = game()
  local list, areaOf = window.sections()
  assert(table.concat(list, ",") == "General,Place,Mage,Rogue" and areaOf.Mage == "Classes")
end

-- Opened and drawn at every level, every kind of setting; Escape knows it; closed again.
do
  local G, settings, window = game()
  window.install()
  assert(G.KitSettings, "the named button for /click")
  G.press(G.KitSettings)
  assert(G.KitSettingsWindow:IsShown(), "not shown")
  assert(G.UISpecialFrames[1] == "KitSettingsWindow", tostring(G.UISpecialFrames[1]))
  for _, section in ipairs({ "General", "Place", "Mage" }) do
    for _, layer in ipairs({ "account", "character", "profile" }) do
      G.press(G.KitSettingsWindow.tabs[layer])
      G.press(G.KitSettingsWindow.sections[section])
      settings.set("a.n", 5, layer)
      settings.set("a.x", 10, layer)
      settings.set("a.cols", 2, layer)
    end
  end
  -- A search lists what matches across sections.
  G.KitSettingsWindow.search:SetText("wrap")
  window.refresh()
  G.press(G.KitSettings)
  assert(not G.KitSettingsWindow:IsShown())
end

-- open: the window at a section, scrolled to a group, whether it was shown or not.
do
  local G, _, window = game()
  window.install()
  window.open("Rogue", "Rogue")
  assert(G.KitSettingsWindow:IsShown(), "opened")
  assert(G.KitSettingsWindow.section == "Rogue", tostring(G.KitSettingsWindow.section))
  window.open("General", "Main")
  assert(G.KitSettingsWindow:IsShown() and G.KitSettingsWindow.section == "General", "moved, still shown")
  window.open("General", "Main")
  assert(G.KitSettingsWindow:IsShown() and G.KitSettingsWindow.section == "General", "the same section again")
end

-- Without profiles: two tabs.
do
  local list = every()
  list.profiles = nil
  local G, _, window = game(list)
  window.install()
  G.press(G.KitSettings)
  assert(G.KitSettingsWindow.tabs.character and not G.KitSettingsWindow.tabs.profile)
end

-- A fight closes it; its end brings it back.
do
  local G, _, window = game()
  window.install()
  G.press(G.KitSettings)
  G.fire("PLAYER_REGEN_DISABLED")
  assert(not G.KitSettingsWindow:IsShown())
  G.fire("PLAYER_REGEN_ENABLED")
  assert(G.KitSettingsWindow:IsShown())
end

-- The pick list: a line per name, None first when asked; a pick calls back and closes it; a
-- click away closes it and is handed to the project's `away`.
do
  local G, _, window = game()
  local picked, away
  window.away = function(mouse) away = mouse end
  window.choose(G.UIParent, { "A", "B" }, function(name) picked = name end, true)
  local popup = G.KitSettingsPicker
  assert(popup:IsShown() and popup.lines[1].name == "" and popup.lines[3].name == "B")
  G.press(popup.lines[3])
  assert(picked == "B" and not popup:IsShown())
  window.choose(G.UIParent, { "A" }, function() end)
  assert(not popup.lines[2]:IsShown(), "a line left over from the longer list")
  G.press(popup.away, "OnMouseDown", "RightButton")
  assert(not popup:IsShown() and away == "RightButton")
  -- A divider is a line that is no name: shown as a rule, never picked, and none left on a later list.
  assert(window.RULE == "-")
  window.choose(G.UIParent, { "A", window.RULE, "B" }, function() end)
  assert(#popup.lines >= 3 and popup.lines[1].name == "A" and popup.lines[2].name == nil and popup.lines[3].name == "B")
  window.choose(G.UIParent, { "X", "Y", "Z" }, function() end)
  assert(popup.lines[2].name == "Y", "a line that was a divider is a name again")
end

-- The confirm box: yes does it, Cancel does not.
do
  local G, _, window = game()
  local done = 0
  window.confirm("Sure?", "Do", function() done = done + 1 end)
  local yes, no
  for _, f in ipairs(G.frames()) do
    if f.text == "Do" then yes = f elseif f.text == "Cancel" then no = f end
  end
  G.press(no)
  window.confirm("Sure?", "Do", function() done = done + 1 end)
  G.press(yes)
  assert(done == 1)
end

-- The minimap button: a left-click the settings, a right-click the profiles; Ctrl+Shift on a
-- profile lends it for the slider's time. The tooltip says the profile and when a loan ends.
do
  local G, settings, window = game()
  window.install()
  window.minimapClick(nil, "LeftButton")
  assert(G.KitSettingsWindow:IsShown())
  window.minimapClick(G.UIParent, "RightButton")
  local popup = G.KitSettingsPicker
  assert(popup:IsShown() and popup.lines[1].label and popup.lines[2].name == "Quiet")
  G.press(popup.lines[2])
  assert(settings.profile() == "Quiet")
  -- a profile's note is its line's tooltip; the name stays as it was, the one in use green
  settings.list.profileNotes = { Quiet = "Fewer reminders" }
  window.minimapClick(G.UIParent, "RightButton")
  assert(popup.show("Quiet") == "|cff40ff40Quiet|r")
  assert(popup.tip("Quiet") == "Fewer reminders" and popup.tip("Default") == nil)
  settings.list.profileNotes = nil
  -- the player's own profiles come after a divider
  settings.create("Mine")
  popup:Hide()
  window.minimapClick(G.UIParent, "RightButton")
  assert(popup.lines[2].name == "Quiet" and popup.lines[3].name == nil and popup.lines[4].name == "Mine",
    tostring(popup.lines[3].name))
  popup:Hide()
  window.minimapClick(G.UIParent, "RightButton")
  G.keys = { control = true, shift = true }
  G.C_Timer.After = function() end
  G.press(popup.lines[1])
  G.keys = {}
  assert(G.KitTimeSlider:IsShown() and settings.profile() == "Quiet")
  for _, f in ipairs(G.frames()) do
    if f.text == "OK" then G.press(f) end
  end
  assert(settings.profile() == "Default" and #settings.lent() == 1)

  local lines = {}
  local tip = { AddLine = function(_, text) lines[#lines + 1] = text end,
    AddDoubleLine = function(_, l, r) lines[#lines + 1] = l .. ": " .. r end }
  window.minimapTooltip(tip)
  local text = table.concat(lines, "\n")
  assert(text:find("Kit: develop", 1, true) and text:find("Profile: |cff40ff40Default|r", 1, true))
  assert(text:find("then Quiet in 1 hour", 1, true) or text:find("then Quiet in 60 minutes", 1, true), text)
  assert(text:find("Right Click: Pick a profile", 1, true))
end

-- The project's hooks: its click first, its state and click lines in the tooltip.
do
  local G, _, window = game()
  local took = {}
  window.install({
    click = function(_, mouse) took[#took + 1] = mouse; return mouse == "LeftButton" end,
    state = function(tip) tip:AddLine("All quiet") end,
    clicks = function(pair) pair("Left Click", "Do a thing") end,
  })
  window.minimapClick(nil, "LeftButton")
  assert(took[1] == "LeftButton" and not (G.KitSettingsWindow and G.KitSettingsWindow:IsShown()))
  window.minimapClick(G.UIParent, "RightButton")
  assert(took[2] == "RightButton" and G.KitSettingsPicker:IsShown())
  local lines = {}
  window.minimapTooltip({ AddLine = function(_, text) lines[#lines + 1] = text end,
    AddDoubleLine = function(_, l, r) lines[#lines + 1] = l .. ": " .. r end })
  local text = table.concat(lines, "\n")
  assert(text:find("All quiet", 1, true) and text:find("Left Click: Do a thing", 1, true))
  assert(not text:find("Pick a profile", 1, true))
end

-- The project's own buttons in the header: left of the search box, the window closes before the click.
do
  local G, _, window = game()
  local seen = {}
  window.install({ buttons = {
    { text = "Tour", click = function() seen[#seen + 1] = G.KitSettingsWindow:IsShown() end },
    { text = "Help", width = 40, click = function() seen[#seen + 1] = "help" end },
  } })
  G.press(G.KitSettings)
  local extra = G.KitSettingsWindow.extra
  assert(#extra == 2 and extra[1].text == "Tour" and extra[2].text == "Help")
  G.press(extra[1])
  assert(seen[1] == false and not G.KitSettingsWindow:IsShown(), "closed before the call")
  G.press(G.KitSettings)
  G.press(extra[2])
  assert(seen[2] == "help")
end


-- A list of places: a pick line for each, keeping a pick through the setting's `put`; Reset takes the set.
do
  local list = every()
  local puts = {}
  for _, s in ipairs(list) do
    if s.key == "a.places" then
      s.put = function(i, name, where) puts[#puts + 1] = { i, name, where } end
    end
  end
  local G, settings, window = game(list)
  window.install()
  G.press(G.KitSettings)
  G.press(G.KitSettingsWindow.sections.Place)
  local function dropdowns()
    local out = {}
    for _, f in ipairs(G.frames()) do
      if f.scripts.OnClick and f.scripts.OnEnter and type(f.text) == "table" then out[#out + 1] = f end
    end
    return out
  end
  local picked
  for _, f in ipairs(dropdowns()) do
    G.press(f)
    local popup = G.KitSettingsPicker
    local names = popup and popup:IsShown() and popup.lines[3] and popup.lines[3].name == "None"
    if names and popup.lines[1].name == "A" then
      G.press(popup.lines[2])
      picked = true
      break
    end
    if popup then popup:Hide() end
  end
  assert(picked and #puts == 1 and puts[1][2] == "B" and puts[1][3] == "character", "a pick goes to put")
  settings.set("a.places", { "B", "A", "None" }, "character")
  local reset
  for _, f in ipairs(G.frames()) do
    if f.text == "Reset" then reset = f end
  end
  assert(reset, "set as a whole: Reset instead of Clear")
  G.press(reset)
  assert(settings.stored("a.places", "character") == nil)
end

-- A setting that `derive`s: it shows the number worked out, dimmed, and typing that number keeps it.
do
  local G, settings, window = game()
  window.install()
  G.press(G.KitSettings)
  G.press(G.KitSettingsWindow.sections.General)
  local function box(text)
    local found
    for _, f in ipairs(G.frames()) do
      if f.scripts.OnEditFocusLost and f.text == text then found = f end
    end
    return found
  end
  local shown = box("42")
  assert(shown and settings.stored("a.th", "character") == nil, "the number worked out is what the box shows")
  shown.scripts.OnEditFocusLost(shown)
  assert(settings.stored("a.th", "character") == 42, "typed as it stands: now kept")
  assert(box("3") and not box("-1"), "other numbers are shown as they are")
end
