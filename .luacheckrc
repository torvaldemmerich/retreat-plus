std = "lua51"
max_line_length = 140
-- Globals this addon defines (WoW requires these names).
globals = {
    "RetreatPlusDB", "RetreatPlusCharDB", "SlashCmdList", "SLASH_RETREATPLUS1", "SLASH_RETREATPLUS2", "UISpecialFrames",
}
-- WoW 3.3.5 + Ascension client globals we read.
read_globals = {
    "geterrorhandler", "CreateFrame", "UIParent", "Minimap", "GameTooltip", "DEFAULT_CHAT_FRAME", "UIErrorsFrame",
    "C_VanityCollection", "Enum", "ItemData", "IsSpellKnown", "GetItemCount", "GetItemCooldown", "GetItemIcon",
    "GetBindLocation", "UnitFactionGroup", "InCombatLockdown", "MouseIsOver", "GetCursorPosition", "GetTime",
    "BreakUpLargeNumbers", "PlaySound", "GetItemQualityColor", "GetItemInfo",
    "strlower", "strtrim", "strmatch", "tinsert", "wipe",
}
files["tests/*.lua"] = { ignore = { "1", "212" } }
files["RetreatPlus/Theme.lua"] = { ignore = { "211", "212" } }
