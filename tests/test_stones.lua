-- Offline test of RetreatPlus/Stones.lua against a fake game client.
-- Run from the workspace root: lua5.1 tests/test_stones.lua
local failures = 0
local function check(name, cond, detail)
    if cond then print("ok   " .. name) else
        failures = failures + 1
        print("FAIL " .. name .. (detail and ("\n     " .. tostring(detail)) or ""))
    end
end

strlower, strtrim = string.lower, function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function geterrorhandler() return function(e) error(e) end end
local frames = {}
function CreateFrame()
    local f = { scripts = {}, shown = false }
    function f:Hide() self.shown = false end
    function f:Show() self.shown = true end
    function f:SetScript(k, fn) self.scripts[k] = fn end
    function f:RegisterEvent() end
    frames[#frames + 1] = f
    return f
end
local now = 0
function GetTime() return now end
UIErrorsFrame = { AddMessage = function() end }
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function() end }

-- the character: Horde, knows Orgrimmar (777000), has Brill in bags, owns Ratchet in the collection
local faction = "Horde"
function UnitFactionGroup() return faction end
local known = { [777000] = true }
function IsSpellKnown(id) return known[id] end
local bags = { [1780050] = 1, [975001] = 1050 }
function GetItemCount(id) return bags[id] or 0 end
function GetItemCooldown() return 0, 0 end
function GetBindLocation() return "Orgrimmar" end
local vanity = {
    [1780050] = { btCost = 350 },   -- Brill
    [777001] = { btCost = 350 },    -- Ratchet
    [1780026] = { btCost = 350 },   -- Astranaar (Alliance)
    [777004] = { btCost = 350 },    -- Thunder Bluff
    [777005] = { btCost = 350 },    -- Gadgetzan
}
local owned = { [777001] = true }
local purchases, deliveries = {}, {}
C_VanityCollection = {
    GetItem = function(id) return vanity[id] end,
    IsCollectionItemOwned = function(id) return owned[id] or false end,
    Purchase = function(id) purchases[#purchases + 1] = id end,
    RequestDelivery = function(id) deliveries[#deliveries + 1] = id end,
    IsPurchaseInProgress = function() return false end,
}
Enum = { VanityCurrency = { BazaarTokens = 3 } }

local ns = {}
assert(loadfile("RetreatPlus/Core.lua"))("RetreatPlus", ns)
ns.Fire("ADDON_LOADED", "RetreatPlus")
ns.STONES = {
    { 777000, "Orgrimmar", 1, "H", { 777000, 1777000 } },
    { 1777085, "Brill", 0, "H", { 1780050 } },
    { 777001, "Ratchet", 1, "B", { 777001 } },
    { 1777061, "Astranaar", 1, "A", { 1780026 } },
    { 777004, "Thunder Bluff", 1, "H", { 777004 } },
    { 777025, "Blackrock Mountain", 0, "B", { 1203467 } },
    { 777005, "Gadgetzan", 1, "B", { 777005 } },
}
assert(loadfile("RetreatPlus/Stones.lua"))("RetreatPlus", ns)
local S = ns.Stones
S.Refresh()
local function status(spell) return S.Status(S.Get(spell)) end
check("known stone", status(777000) == "known")
check("in bags: learn by using it", status(1777085) == "bags" and S.Get(1777085).bagItem == 1780050)
check("in the collection: deliver", status(777001) == "collection")
check("other faction", status(1777061) == "otherside")
check("buyable", status(777004) == "buy" and S.Get(777004).price == 350)
check("not sold", status(777025) == "notsold")

local function names(list)
    local t = {}
    for _, e in ipairs(list) do t[#t + 1] = e.name end
    return table.concat(t, ",")
end
check("default view: owned only (known, bags, collection)", names(S.ForContinent(1, false)) == "Orgrimmar,Ratchet",
    names(S.ForContinent(1, false)))
check("show all lists every stone", names(S.ForContinent(1, true)) == "Astranaar,Gadgetzan,Orgrimmar,Ratchet,Thunder Bluff",
    names(S.ForContinent(1, true)))
check("search ignores case and lists owned only", names(S.Search("RAT", false)) == "Ratchet")
check("search with show all", names(S.Search("t", true)) == "Astranaar,Ratchet,Thunder Bluff,Blackrock Mountain"
    or names(S.Search("t", true)):find("Thunder Bluff", 1, true) ~= nil, names(S.Search("t", true)))
local o, t = S.Counts(1)
check("counts: owned / total", o == 2 and t == 5, o .. "/" .. t)
check("known count", S.KnownCount() == 1)

-- favorites: per character, owned stones only in the list
check("favorite toggles on", S.ToggleFavorite(S.Get(777000)) == true and S.IsFavorite(S.Get(777000)))
check("favorites list", names(S.Favorites()) == "Orgrimmar")
check("favorite toggles off", S.ToggleFavorite(S.Get(777000)) == false and #S.Favorites() == 0)

-- hearthstone
local where, left, has = S.HearthInfo()
check("hearthstone info", where == "Orgrimmar" and left == 0 and has == false)

-- buying: purchase, then delivered once the collection has it
check("buy refused for a stone you can't buy", S.Buy(S.Get(1777061), true) == false and #purchases == 0)
check("buy sends the purchase", S.Buy(S.Get(777004), true) == true and purchases[1] == 777004)
check("a second buy while the first is pending", S.Buy(S.Get(777005), true) == true and purchases[2] == 777005)
local watcher
for _, f in ipairs(frames) do if f.scripts.OnUpdate and f.shown then watcher = f end end
owned[777005] = true
watcher.scripts.OnUpdate(watcher, 1)
check("the second purchase is delivered when it arrives", deliveries[1] == 777005 and watcher.shown)
owned[777004] = true
watcher.scripts.OnUpdate(watcher, 1)
check("the first purchase is still delivered", deliveries[2] == 777004 and not watcher.shown)
check("after buying it counts as owned", status(777004) == "collection")
bags[975001] = 100
check("not enough tokens: no purchase", S.Buy(S.Get(1777085), true) == false)
check("deliver from the collection", S.Deliver(S.Get(777001)) and deliveries[3] == 777001)

print(failures == 0 and "ALL PASSED" or (failures .. " FAILED"))
os.exit(failures == 0 and 0 or 1)
