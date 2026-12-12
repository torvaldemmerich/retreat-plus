-- Stones: what each Stone of Retreat is to this character (known, in bags, in the collection, buyable ...), the
-- lists the menu shows, favorites, and buying / delivering through the Vanity collection.
-- A stone item teaches a teleport spell when used, so "known" means the character knows that spell.
local _, ns = ...
local Stones = {}
ns.Stones = Stones

local HEARTHSTONE = 6948
local BAZAAR_TOKEN = 975001
local WATCH_FOR = 20 -- seconds to wait for a purchase to show up in the collection

Stones.HEARTHSTONE = HEARTHSTONE
Stones.CONTINENTS = {
    { id = 0, name = "Eastern Kingdoms", short = "EK" },
    { id = 1, name = "Kalimdor", short = "Kal" },
}
local SHORT = { [0] = "EK", [1] = "Kal" }

local entries, bySpell = {}, {}

local function Build()
    if #entries > 0 then return end
    for _, s in ipairs(ns.STONES or {}) do
        local e = { spell = s[1], name = s[2], continent = s[3], side = s[4], items = s[5] }
        e.lname = strlower(e.name)
        e.short = SHORT[e.continent]
        entries[#entries + 1] = e
        bySpell[e.spell] = e
    end
    table.sort(entries, function(a, b) return a.lname < b.lname end)
end

function Stones.PlayerSide()
    return UnitFactionGroup("player") == "Alliance" and "A" or "H"
end

local function Collection() return C_VanityCollection end

-- The stone's entry in the Vanity collection (first of its items the collection has), with its price.
local function VanityInfo(e)
    if e.vanity then return end
    local vc = Collection()
    if not (vc and vc.GetItem) then return end
    for _, id in ipairs(e.items) do
        local ok, item = pcall(vc.GetItem, id)
        if ok and item then
            e.vanity = id
            e.price = tonumber(item.btCost) or 0
            return
        end
    end
end

-- Reads the character's state for every stone. Cheap; called when spells, bags or the collection change.
function Stones.Refresh()
    Build()
    local mine = Stones.PlayerSide()
    local vc = Collection()
    for _, e in ipairs(entries) do
        e.known = IsSpellKnown(e.spell) and true or false
        e.usable = e.side == "B" or e.side == mine
        e.bagItem = nil
        for _, id in ipairs(e.items) do
            if (GetItemCount(id) or 0) > 0 then e.bagItem = id break end
        end
        VanityInfo(e)
        e.inCollection = e.vanity and vc and vc.IsCollectionItemOwned and vc.IsCollectionItemOwned(e.vanity) and true or false
    end
end

-- known | bags (learn it by using it) | collection (deliver it) | buy | otherside | notsold
function Stones.Status(e)
    if e.known then return "known" end
    if not e.usable then return "otherside" end
    if e.bagItem then return "bags" end
    if e.inCollection then return "collection" end
    if e.vanity and (e.price or 0) > 0 then return "buy" end
    return "notsold"
end

-- Owned = known, or the item is yours (bags or collection): what the menu lists by default.
function Stones.IsOwned(e)
    local s = Stones.Status(e)
    return s == "known" or s == "bags" or s == "collection"
end

local function Visible(e, showAll) return showAll or Stones.IsOwned(e) end

function Stones.All() Build() return entries end
function Stones.Get(spell) Build() return bySpell[spell] end

function Stones.ForContinent(id, showAll)
    local out = {}
    for _, e in ipairs(Stones.All()) do
        if e.continent == id and Visible(e, showAll) then out[#out + 1] = e end
    end
    return out
end

function Stones.Search(text, showAll)
    local q = strlower(strtrim(text or ""))
    local out = {}
    if q == "" then return out end
    for _, e in ipairs(Stones.All()) do
        if Visible(e, showAll) and e.lname:find(q, 1, true) then out[#out + 1] = e end
    end
    return out
end

-- counts for a continent: owned, total
function Stones.Counts(id)
    local owned, total = 0, 0
    for _, e in ipairs(Stones.All()) do
        if e.continent == id then
            total = total + 1
            if Stones.IsOwned(e) then owned = owned + 1 end
        end
    end
    return owned, total
end

function Stones.KnownCount()
    local n = 0
    for _, e in ipairs(Stones.All()) do
        if e.known then n = n + 1 end
    end
    return n
end

-- Favorites (per character: the stones differ by faction) ------------------------------------------------------

function Stones.IsFavorite(e) return ns.char and ns.char.favorites[e.spell] or false end

function Stones.ToggleFavorite(e)
    local favs = ns.char.favorites
    favs[e.spell] = (not favs[e.spell]) or nil
    ns.Fire("STONES_CHANGED")
    return favs[e.spell] ~= nil
end

function Stones.Favorites()
    local out = {}
    for _, e in ipairs(Stones.All()) do
        if Stones.IsFavorite(e) and Stones.IsOwned(e) then out[#out + 1] = e end
    end
    return out
end

-- An item's icon, with a stone icon when the client can't say yet (CoA clears the item cache at every start).
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Rune_01"
function Stones.ItemIcon(itemID)
    return (itemID and GetItemIcon and GetItemIcon(itemID)) or FALLBACK_ICON
end

-- Hearthstone ----------------------------------------------------------------------------------------------------

function Stones.HearthInfo()
    local start, duration = GetItemCooldown(HEARTHSTONE)
    local left = (start and start > 0 and duration and duration > 0) and (start + duration - GetTime()) or 0
    return GetBindLocation and GetBindLocation() or nil, left, (GetItemCount(HEARTHSTONE) or 0) > 0
end

-- Bazaar Tokens, buying, delivering --------------------------------------------------------------------------------

function Stones.Tokens()
    local id = (ItemData and ItemData.BAZAAR_TOKENS) or BAZAAR_TOKEN
    return GetItemCount(id) or 0
end

function Stones.PurchaseInProgress()
    local vc = Collection()
    return vc and vc.IsPurchaseInProgress and vc.IsPurchaseInProgress() or false
end

-- Purchases waiting to show up in the collection, by vanity item id: { send = bool, giveUpAt = time, name = text }.
-- Several can be pending at once (two quick buys), each is delivered when its own item arrives.
local pending = {}
local watcher = CreateFrame("Frame")
watcher:Hide()
watcher.wait = 0
watcher:SetScript("OnUpdate", function(self, elapsed)
    self.wait = self.wait - elapsed
    if self.wait > 0 then return end
    self.wait = 0.5
    local vc, now, changed = Collection(), GetTime(), false
    for id, w in pairs(pending) do
        if vc.IsCollectionItemOwned(id) then
            pending[id] = nil
            changed = true
            if w.send then
                vc.RequestDelivery(id)
                ns.Notice("Bought " .. w.name .. ". It is on its way to your bags.", 0.21, 0.93, 0.73)
            else
                ns.Notice("Bought " .. w.name .. ". It is in your Vanity collection.", 0.21, 0.93, 0.73)
            end
        elseif now > w.giveUpAt then
            pending[id] = nil
            ns.Print("The purchase of " .. w.name .. " has not shown up yet. If it went through, it is in your Vanity collection.")
        end
    end
    if changed then
        Stones.Refresh()
        ns.Fire("STONES_CHANGED")
    end
    if next(pending) == nil then self:Hide() end
end)

-- Buys the stone with Bazaar Tokens (the caller has shown the confirmation). send: deliver it to the bags after.
function Stones.Buy(e, send)
    local vc = Collection()
    if Stones.Status(e) ~= "buy" or not (vc and vc.Purchase) then return false end
    if Stones.Tokens() < (e.price or 0) then return false end
    local currency = Enum and Enum.VanityCurrency and Enum.VanityCurrency.BazaarTokens
    vc.Purchase(e.vanity, currency)
    pending[e.vanity] = { send = send, giveUpAt = GetTime() + WATCH_FOR, name = "Stone of Retreat: " .. e.name }
    watcher.wait = 0.5
    watcher:Show()
    return true
end

-- Sends a stone you own in the collection to your bags.
function Stones.Deliver(e)
    local vc = Collection()
    if not (e.vanity and vc and vc.RequestDelivery) then return false end
    vc.RequestDelivery(e.vanity)
    return true
end
