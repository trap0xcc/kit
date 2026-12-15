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
  },
}
