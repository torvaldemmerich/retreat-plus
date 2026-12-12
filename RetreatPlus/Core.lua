-- Retreat Plus: a minimap menu of your Stones of Retreat (Conquest of Azeroth).
-- Core: saved settings, a small event bus and the slash command.
local addonName, ns = ...
ns.name = addonName
ns.version = "0.1.0"

local DEFAULTS = {
    minimapAngle = 215,   -- degrees around the minimap
    hideMinimap = false,
    showAll = false,      -- also list the stones you don't know yet
    sendToBags = true,    -- after buying, deliver the stone from the collection to your bags
}

local frame = CreateFrame("Frame")
local handlers = {}

-- ns.On(event, fn): game events and the addon's own ("STONES_CHANGED").
function ns.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        if not event:find("^STONES_") then frame:RegisterEvent(event) end
    end
    local list = handlers[event]
    list[#list + 1] = fn
end

function ns.Fire(event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], event, ...)
        if not ok then geterrorhandler()(err) end
    end
end

frame:SetScript("OnEvent", function(_, event, ...) ns.Fire(event, ...) end)

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff35eebbRetreat Plus:|r " .. tostring(msg))
end

-- A short message in the middle of the screen (the game's own error/notice line).
function ns.Notice(msg, r, g, b)
    UIErrorsFrame:AddMessage(msg, r or 1, g or 0.82, b or 0, 1, 3)
end

ns.On("ADDON_LOADED", function(_, name)
    if name ~= addonName then return end
    RetreatPlusDB = RetreatPlusDB or {}
    for k, v in pairs(DEFAULTS) do
        if RetreatPlusDB[k] == nil then RetreatPlusDB[k] = v end
    end
    RetreatPlusCharDB = RetreatPlusCharDB or {}
    RetreatPlusCharDB.favorites = RetreatPlusCharDB.favorites or {}
    ns.db, ns.char = RetreatPlusDB, RetreatPlusCharDB
end)

SLASH_RETREATPLUS1 = "/retreat"
SLASH_RETREATPLUS2 = "/retreatplus"
SlashCmdList.RETREATPLUS = function(msg)
    local cmd = strlower(strtrim(msg or ""))
    if cmd == "" then
        ns.Menu:Toggle()
    elseif cmd == "minimap" then
        ns.db.hideMinimap = not ns.db.hideMinimap
        ns.MinimapButton:Update()
        ns.Print("Minimap button " .. (ns.db.hideMinimap and "hidden. /retreat minimap shows it again." or "shown."))
    else
        ns.Print("/retreat - open or close the menu")
        ns.Print("/retreat minimap - show or hide the minimap button")
    end
end
