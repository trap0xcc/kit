-- Every global lib/ reads or writes, checked to exist in the WoW Forever client before it was
-- added here. This list is the kit's record of the game APIs it depends on; a project that
-- vendors the kit adds these to its own list.
return {
  -- Globals lib/ sets, or sets fields on.
  globals = {},
  -- Game API it only reads.
  read = {
    -- Frames (both projects use them; seen in the client).
    "CreateFrame", "GameTooltip",
    -- The chat tab (TrapPort's; not all yet seen in the client: chat.lua checks each first).
    "NUM_CHAT_WINDOWS", "GetChatWindowInfo", "FCF_OpenNewWindow", "ChatFrame_RemoveAllMessageGroups",
    "ChatFrame_AddMessageGroup", "RemoveChatWindowChannel", "FCF_SelectDockFrame",
    -- The settings (both projects; seen in the client). PlayerName's text is the whole name.
    "PlayerName", "UnitName", "UnitClass", "UnitRace", "UnitLevel", "UnitFactionGroup", "time", "C_Timer",
    -- The settings window and minimap button (both projects; seen in the client).
    "UIParent", "UISpecialFrames", "GameFontHighlightSmall", "GetCursorPosition", "GetPhysicalScreenSize",
    "InCombatLockdown", "GetCurrentKeyBoardFocus", "IsControlKeyDown", "IsShiftKeyDown", "LibStub",
    -- The helpers from TrapAuras' library (on its own list, seen in the client; each optional one
    -- checked before use).
    "AuraUtil", "C_ChatInfo", "C_Container", "C_Item", "C_UnitAuras", "Enum", "GetBuildInfo",
    "GetInventoryItemCooldown", "GetInventoryItemID", "GetItemCooldown", "GetItemInfo", "GetItemInfoInstant",
    "GetTime", "GetWeaponEnchantInfo", "IsResting", "NUM_TOTAL_EQUIPPED_BAG_SLOTS", "SendChatMessage", "UnitAura",
    -- Debug lines (TrapAuras' log: issecretvalue only where the client has it).
    "issecretvalue", "date",
  },
}
