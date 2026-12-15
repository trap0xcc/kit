-- chat, chat-window and log: the project's lines go to its tab when there is one.
local mock = require("mock")

local G = mock.game()
G.issecretvalue = function(v) return v == "secret" end
G.KitLog = {}
local ns = mock.kit(G, { "chat", "chat-window", "log" }, { brand = mock.brand() })
local chat, window, log = ns.require("chat"), ns.require("chat-window"), ns.require("log")

-- No tab: the main window.
chat.say("hello")
assert(G.printed[1] == "|cff69ccf0Kit:|r hello" and chat.tab() == nil)

-- Made with its groups, an old channel taken off; said in the tab.
local removed = {}
G.RemoveChatWindowChannel = function(id, channel) removed[#removed + 1] = id .. channel end
local tab = window.make({ "SYSTEM", "WHISPER" }, { "Trade" }, "made")
assert(tab and chat.tab() == tab and tab.groups[2] == "WHISPER" and removed[1] == tab.id .. "Trade")
assert(tab.lines[1] == "|cff69ccf0Kit:|r made" and #G.printed == 1)

-- Made again: the same tab, its groups set again.
assert(window.make({ "SYSTEM" }) == tab and #tab.groups == 1)

-- Found without NUM_CHAT_WINDOWS, as the client's ten.
G.NUM_CHAT_WINDOWS = nil
assert(chat.tab() == tab)
G.NUM_CHAT_WINDOWS = 10

-- An update adds the groups it lacks, once.
window.update({ "SYSTEM", "PARTY" })
window.update({ "SYSTEM", "PARTY" })
assert(#tab.groups == 2 and tab.groups[2] == "PARTY")

-- Brought to the front of its dock.
local selected
G.FCF_SelectDockFrame = function(frame) selected = frame end
window.show()
assert(selected == tab)

-- A client without a chat function: said, not an error.
G.FCF_OpenNewWindow = nil
assert(window.make({}) == nil and tab.lines[#tab.lines]:find("no FCF_OpenNewWindow", 1, true))

-- Debug lines: in the tab, grey; kept in the sink with a restricted value hidden; off says nothing.
log.sink = "KitLog"
log.print("ui", "click", "secret", 3)
assert(tab.lines[#tab.lines] == "|cff888888[Kit ui]|r click <restricted> 3")
assert(G.KitLog[1]:find("%[ui%] click <restricted> 3$"))
log.on = false
local n = #tab.lines
log.print("ui", "x")
assert(#tab.lines == n and #G.KitLog == 1, "said while off")

-- With `hint` and no tab: one line on how to make it, then only the sink.
local G2 = mock.game()
local ns2 = mock.kit(G2, { "chat", "log" }, { brand = mock.brand() })
local log2 = ns2.require("log")
log2.hint = true
log2.print("ui", "a")
log2.print("ui", "b")
assert(#G2.printed == 1 and G2.printed[1]:find("named Kit", 1, true))
