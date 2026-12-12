-- Menu: Hearthstone, a search box, one row per continent (hover: a window on the left with that continent's
-- stones), and your favorites. Left-click a stone: teleport (or learn it from your bags, deliver it from the
-- collection, buy it). Right-click: add to / remove from favorites.
--
-- Stones are secure action buttons (casting a spell or using an item from an addon is protected), so the menu is
-- built and changed only out of combat, and it closes when combat starts.
local _, ns = ...
local T = ns.Theme
local Stones = ns.Stones
local Menu = {}
ns.Menu = Menu

local WIDTH, FLY_W, ROW_H, PAD = 256, 236, 26, 8
local SEARCH_ROWS, FLY_ROWS, FAV_ROWS = 10, 16, 10
-- Horde / Alliance logo in front of each faction stone (the friends list's faction icons); shared stones have none.
local SIDE_ICON = { H = "Interface\\FriendsFrame\\PlusManz-Horde", A = "Interface\\FriendsFrame\\PlusManz-Alliance" }
local STAR = "Interface\\Common\\ReputationStar"

local function Color(c) return c[1], c[2], c[3] end

-- Rows ----------------------------------------------------------------------------------------------------------

local function RowTooltip(row)
    local e = row.entry
    if not e then return end
    GameTooltip:SetOwner(row, row.tipAnchor or "ANCHOR_RIGHT")
    GameTooltip:SetText("Stone of Retreat: " .. e.name, 1, 1, 1)
    local c = T.c
    local sideText = (e.side == "H" and "Horde") or (e.side == "A" and "Alliance") or "Both factions"
    GameTooltip:AddLine(sideText .. "  ·  " .. (e.continent == 0 and "Eastern Kingdoms" or "Kalimdor"), Color(c.muted))
    local status = Stones.Status(e)
    if status == "known" then
        GameTooltip:AddLine("Left-click: teleport", Color(c.accentHi))
        GameTooltip:AddLine(Stones.IsFavorite(e) and "Right-click: remove from Favorites" or "Right-click: add to Favorites",
            Color(c.light))
    elseif status == "bags" then
        GameTooltip:AddLine("In your bags. Left-click: use it to learn the teleport", Color(c.accentHi), true)
    elseif status == "collection" then
        GameTooltip:AddLine("In your Vanity collection. Left-click: send it to your bags", Color(c.accentHi), true)
    elseif status == "buy" then
        GameTooltip:AddLine("Left-click: buy for " .. e.price .. " Bazaar Tokens", Color(c.added))
    elseif status == "otherside" then
        GameTooltip:AddLine((e.side == "H" and "Horde" or "Alliance") .. " characters only", Color(c.danger))
    else
        GameTooltip:AddLine("Not sold for Bazaar Tokens", Color(c.muted))
    end
    GameTooltip:Show()
end

local function RowClick(row, button)
    local e = row.entry
    if not e or InCombatLockdown() then return end
    local status = Stones.Status(e)
    if button == "RightButton" then
        if status == "known" then
            local on = Stones.ToggleFavorite(e)
            ns.Notice(e.name .. (on and " added to Favorites" or " removed from Favorites"), 1, 0.81, 0.36)
        else
            ns.Notice("Only stones you know can be favorites")
        end
        return
    end
    -- the secure handler has already cast the spell or used the item for "known" and "bags"
    if status == "known" or status == "bags" then
        Menu:Hide()
    elseif status == "collection" then
        if Stones.Deliver(e) then ns.Notice("Stone of Retreat: " .. e.name .. " is on its way to your bags", 0.21, 0.93, 0.73) end
    elseif status == "buy" then
        ns.BuyPrompt:Open(e)
    elseif status == "otherside" then
        ns.Notice("Stone of Retreat: " .. e.name .. " is for " .. (e.side == "H" and "Horde" or "Alliance") .. " characters only")
    else
        ns.Notice("Stone of Retreat: " .. e.name .. " is not sold for Bazaar Tokens")
    end
end

local function NewRow(parent, width)
    local b = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    b:SetSize(width, ROW_H)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture(T.c.selection[1], T.c.selection[2], T.c.selection[3], 1)
    b.side = b:CreateTexture(nil, "ARTWORK")
    b.side:SetSize(14, 14)
    b.side:SetPoint("LEFT", 5, 0)
    b.star = b:CreateTexture(nil, "OVERLAY")
    b.star:SetSize(12, 12)
    b.star:SetPoint("RIGHT", -6, 0)
    b.star:SetTexture(STAR)
    b.star:SetTexCoord(0, 0.5, 0, 0.5)
    b.meta = T.Text(b, 10, T.c.muted, T.font.bold)
    b.meta:SetPoint("RIGHT", -22, 0)
    b.meta:SetJustifyH("RIGHT")
    b.label = T.Text(b, 12, T.c.text, T.font.body)
    b.label:SetPoint("LEFT", 22, 0)
    b.label:SetPoint("RIGHT", b.meta, "LEFT", -6, 0)
    b.label:SetHeight(ROW_H)
    b:HookScript("OnClick", RowClick)
    b:SetScript("OnEnter", RowTooltip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

-- Out of combat only: the secure attributes say what a left-click does.
local function SetRow(row, e, showContinent)
    row.entry = e
    local status = Stones.Status(e)
    if status == "known" then
        row:SetAttribute("type1", "spell")
        row:SetAttribute("spell1", e.spell)
    elseif status == "bags" then
        row:SetAttribute("type1", "item")
        row:SetAttribute("item1", "item:" .. e.bagItem)
    else
        row:SetAttribute("type1", nil)
    end
    local owned = Stones.IsOwned(e)
    row.label:SetText(e.name)
    T.SetTextColor(row.label, owned and T.c.text or T.c.lockedFg)
    local icon = SIDE_ICON[e.side]
    if icon then
        row.side:SetTexture(icon) -- full colour even when the name is greyed out
        row.side:Show()
    else
        row.side:Hide()
    end
    local meta, mc
    mc = T.c.muted
    if status == "known" then
        meta = showContinent and e.short or ""
    elseif status == "bags" then
        meta, mc = "IN BAGS", T.c.accentHi
    elseif status == "collection" then
        meta, mc = "DELIVER", T.c.accentHi
    elseif status == "buy" then
        meta, mc = tostring(e.price), Stones.Tokens() >= e.price and T.c.added or T.c.danger
    elseif status == "otherside" then
        meta = "" -- the faction logo says whose it is
    else
        meta, mc = "NOT SOLD", T.c.lockedFg
    end
    row.meta:SetText(meta)
    T.SetTextColor(row.meta, mc)
    T.Shown(row.star, Stones.IsFavorite(e))
    row:Show()
end

local function Pool(list, parent, width, n, anchor)
    for i = #list + 1, n do
        local r = NewRow(parent, width)
        r.tipAnchor = anchor
        list[i] = r
    end
end

-- The menu ----------------------------------------------------------------------------------------------------------

local function Label(parent, text, color)
    local l = T.Text(parent, 10, color or T.c.muted, T.font.head)
    l:SetText(text)
    return l
end

function Menu:Create()
    if self.frame then return end
    local f = CreateFrame("Frame", "RetreatPlusMenu", UIParent)
    T.Paint(f, T.c.surface, T.c.border2, "round")
    f:SetFrameStrata("DIALOG")
    f:SetWidth(WIDTH)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:Hide()
    tinsert(UISpecialFrames, "RetreatPlusMenu") -- Esc closes it
    self.frame = f

    self.title = T.Text(f, 13, T.c.text, T.font.head)
    self.title:SetText("Stones of Retreat")
    self.count = T.Text(f, 11, T.c.muted, T.font.body)

    self.showAll = T.Check(f, "Show stones I don't know yet")
    self.showAll.onChange = function(on)
        ns.db.showAll = on
        Menu:Render()
    end

    self.search = T.EditBox(f, WIDTH - PAD * 2, 28, "Search stones")
    self.search:SetScript("OnTextChanged", function(e)
        e:UpdatePlaceholder()
        Menu:Render()
    end)

    -- Hearthstone
    local h = CreateFrame("Button", nil, f, "SecureActionButtonTemplate")
    h:SetSize(WIDTH - PAD * 2, 40)
    h:RegisterForClicks("LeftButtonUp")
    h:SetAttribute("type1", "item")
    h:SetAttribute("item1", "item:" .. Stones.HEARTHSTONE)
    T.Paint(h, T.c.card, T.c.border, 1)
    local hl = h:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture(1, 1, 1, 0.05)
    h.icon = h:CreateTexture(nil, "ARTWORK")
    h.icon:SetSize(28, 28)
    h.icon:SetPoint("LEFT", 6, 0)
    h.icon:SetTexture(GetItemIcon and GetItemIcon(Stones.HEARTHSTONE) or "Interface\\Icons\\INV_Misc_Rune_01")
    h.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    h.name = T.Text(h, 12, T.c.text, T.font.bold)
    h.name:SetPoint("TOPLEFT", h.icon, "TOPRIGHT", 9, 0)
    h.name:SetText("Hearthstone")
    h.where = T.Text(h, 11, T.c.muted, T.font.body)
    h.where:SetPoint("BOTTOMLEFT", h.icon, "BOTTOMRIGHT", 9, 0)
    h.state = T.Text(h, 11, T.c.accentHi, T.font.body)
    h.state:SetPoint("RIGHT", -8, 0)
    h:HookScript("OnClick", function() if not InCombatLockdown() then Menu:Hide() end end)
    h:SetScript("OnUpdate", function(btn, elapsed)
        btn.wait = (btn.wait or 0) - elapsed
        if btn.wait > 0 then return end
        btn.wait = 1
        Menu:UpdateHearth()
    end)
    self.hearth = h

    -- continents
    self.contLabel = Label(f, "BY CONTINENT")
    self.contRows = {}
    for i, c in ipairs(Stones.CONTINENTS) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(WIDTH - PAD * 2, 30)
        b.bg = T.Rect(b, T.c.selection, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:Hide()
        b.edge = T.Rect(b, T.c.accent, "BORDER")
        b.edge:SetPoint("TOPLEFT")
        b.edge:SetPoint("BOTTOMLEFT")
        b.edge:SetWidth(2)
        b.edge:Hide()
        b.name = T.Text(b, 12, T.c.text, T.font.body)
        b.name:SetPoint("LEFT", 10, 0)
        b.name:SetText(c.name)
        b.count = T.Text(b, 11, T.c.muted, T.font.body)
        b.count:SetPoint("RIGHT", -10, 0)
        b.continent = c
        b:SetScript("OnEnter", function(btn) Menu:OpenFlyout(btn) end)
        self.contRows[i] = b
    end

    -- search results
    self.resultLabel = Label(f, "")
    self.resultRows = {}
    self.resultOffset = 0

    -- favorites
    self.favLabel = Label(f, "FAVORITES", T.c.added)
    self.favRows = {}
    -- dividers: under the Hearthstone, under the continents (or search results), under the favorites; then the two
    -- mouse hints in small type
    local function Divider()
        local d = T.Rect(f, T.c.border, "ARTWORK")
        d:SetSize(WIDTH - PAD * 2, 1)
        return d
    end
    self.dividerTop, self.dividerMid, self.divider = Divider(), Divider(), Divider()
    self.hint1 = T.Text(f, 9, T.c.muted, T.font.body)
    self.hint1:SetText("Left-click: teleport")
    self.hint2 = T.Text(f, 9, T.c.muted, T.font.body)
    self.hint2:SetText("Right-click: add to Favorites (stones you own)")
    self.tokensLabel = T.Text(f, 11, T.c.muted, T.font.body)
    self.tokensLabel:SetText("Bazaar Tokens")
    self.tokens = T.Text(f, 11, T.c.added, T.font.bold)

    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta)
        if Menu.searching and not InCombatLockdown() then
            Menu.resultOffset = math.max(0, Menu.resultOffset - delta)
            Menu:Render()
        end
    end)
    f:SetScript("OnHide", function()
        Menu.flyout:Hide()
        if ns.BuyPrompt.frame then ns.BuyPrompt.frame:Hide() end
    end)
    f:SetScript("OnUpdate", function()
        if Menu.dirty and not InCombatLockdown() then Menu:Render() end
    end)

    self:CreateFlyout()
end

-- Layout helper: places a region at the running y and moves y down by its height (plus a gap).
local function Stack(region, y, height, gap, x)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", Menu.frame, "TOPLEFT", x or PAD, y)
    region:Show()
    return y - height - (gap or 6)
end

function Menu:UpdateHearth()
    local h = self.hearth
    local where, left, has = Stones.HearthInfo()
    h.where:SetText(where or "")
    if not has then
        h.state:SetText("Not in bags")
        T.SetTextColor(h.state, T.c.lockedFg)
    elseif left > 0 then
        h.state:SetText(left >= 60 and (math.ceil(left / 60) .. " min") or (math.ceil(left) .. " sec"))
        T.SetTextColor(h.state, T.c.muted)
    else
        h.state:SetText("Ready")
        T.SetTextColor(h.state, T.c.accentHi)
    end
end

function Menu:Render()
    local f = self.frame
    if not (f and f:IsShown()) then return end
    if InCombatLockdown() then self.dirty = true return end
    self.dirty = false
    Stones.Refresh()
    local showAll = ns.db.showAll
    local query = self.search:GetText() or ""
    self.searching = strtrim(query) ~= ""

    local y = -PAD
    self.title:ClearAllPoints()
    self.title:SetPoint("TOPLEFT", PAD + 2, y - 2)
    self.count:ClearAllPoints()
    self.count:SetPoint("TOPRIGHT", -PAD - 2, y - 3)
    self.count:SetText(Stones.KnownCount() .. " known")
    y = y - 24
    self.showAll:SetChecked(showAll)
    y = Stack(self.showAll, y, 18, 6, PAD + 2)
    y = Stack(self.search, y, 28, 6)
    self:UpdateHearth()
    y = Stack(self.hearth, y, 40, 8)
    y = Stack(self.dividerTop, y, 1, 6)

    -- continents, or the search results
    for _, b in ipairs(self.contRows) do b:Hide() end
    for _, r in ipairs(self.resultRows) do r:Hide() end
    self.contLabel:Hide()
    self.resultLabel:Hide()
    if self.searching then
        self.flyout:Hide()
        local found = Stones.Search(query, showAll)
        self.resultOffset = math.min(self.resultOffset, math.max(0, #found - SEARCH_ROWS))
        self.resultLabel:SetText(#found .. (#found == 1 and " STONE" or " STONES")
            .. (#found > SEARCH_ROWS and "  ·  SCROLL FOR MORE" or ""))
        y = Stack(self.resultLabel, y, 12, 4, PAD + 4)
        Pool(self.resultRows, f, WIDTH - PAD * 2, math.min(#found, SEARCH_ROWS), "ANCHOR_RIGHT")
        for i = 1, math.min(#found - self.resultOffset, SEARCH_ROWS) do
            local row = self.resultRows[i]
            SetRow(row, found[self.resultOffset + i], true)
            y = Stack(row, y, ROW_H, 0)
        end
        if #found == 0 then y = y - 4 end
    else
        self.resultOffset = 0
        y = Stack(self.contLabel, y, 12, 4, PAD + 4)
        for _, b in ipairs(self.contRows) do
            local owned, total = Stones.Counts(b.continent.id)
            b.count:SetText(showAll and (owned .. " / " .. total) or tostring(owned))
            b.y = y
            y = Stack(b, y, 30, 0)
        end
        if self.flyout:IsShown() then self:FillFlyout() end
    end

    -- favorites
    y = y - 6
    y = Stack(self.dividerMid, y, 1, 6)
    y = Stack(self.favLabel, y, 12, 4, PAD + 4)
    local favs = Stones.Favorites()
    Pool(self.favRows, f, WIDTH - PAD * 2, math.min(#favs, FAV_ROWS), "ANCHOR_RIGHT")
    for _, r in ipairs(self.favRows) do r:Hide() end
    for i = 1, math.min(#favs, FAV_ROWS) do
        SetRow(self.favRows[i], favs[i], true)
        y = Stack(self.favRows[i], y, ROW_H, 0)
    end

    -- footer: divider, the two hints, Bazaar Tokens
    y = y - 6
    y = Stack(self.divider, y, 1, 6)
    y = Stack(self.hint1, y, 11, 1, PAD + 2)
    y = Stack(self.hint2, y, 11, 6, PAD + 2)
    self.tokensLabel:ClearAllPoints()
    self.tokensLabel:SetPoint("TOPLEFT", PAD + 2, y)
    self.tokens:ClearAllPoints()
    self.tokens:SetPoint("TOPRIGHT", -PAD - 2, y)
    self.tokens:SetText(BreakUpLargeNumbers and BreakUpLargeNumbers(Stones.Tokens()) or tostring(Stones.Tokens()))
    y = y - 16
    f:SetHeight(-y + PAD)
end

-- Flyout: the hovered continent's stones, to the left of the menu --------------------------------------------------

function Menu:CreateFlyout()
    local fl = CreateFrame("Frame", nil, self.frame)
    T.Paint(fl, T.c.surface, T.c.border2, "round")
    fl:SetWidth(FLY_W)
    fl:SetFrameLevel(self.frame:GetFrameLevel() + 5)
    fl:EnableMouse(true)
    fl:EnableMouseWheel(true)
    fl:Hide()
    fl.title = T.Text(fl, 12, T.c.text, T.font.head)
    fl.title:SetPoint("TOPLEFT", 10, -9)
    fl.count = T.Text(fl, 11, T.c.muted, T.font.body)
    fl.count:SetPoint("TOPRIGHT", -10, -10)
    fl.more = T.Text(fl, 10, T.c.muted, T.font.body)
    fl.rows = {}
    fl.offset = 0
    fl:SetScript("OnMouseWheel", function(_, delta)
        if InCombatLockdown() then return end
        fl.offset = math.max(0, fl.offset - delta)
        Menu:FillFlyout()
    end)
    -- closes a moment after the mouse leaves both the flyout and its continent row
    fl:SetScript("OnUpdate", function(frame, elapsed)
        local row = Menu.flyRow
        if MouseIsOver(frame) or (row and MouseIsOver(row)) then
            frame.away = 0
        else
            frame.away = (frame.away or 0) + elapsed
            if frame.away > 0.3 and not InCombatLockdown() then
                frame:Hide()
            end
        end
    end)
    fl:SetScript("OnHide", function()
        if Menu.flyRow then
            Menu.flyRow.bg:Hide()
            Menu.flyRow.edge:Hide()
        end
        Menu.flyRow = nil
    end)
    self.flyout = fl
end

function Menu:OpenFlyout(row)
    if InCombatLockdown() or self.searching then return end
    local fl = self.flyout
    if self.flyRow and self.flyRow ~= row then
        self.flyRow.bg:Hide()
        self.flyRow.edge:Hide()
    end
    if self.flyRow ~= row then fl.offset = 0 end
    self.flyRow = row
    row.bg:Show()
    row.edge:Show()
    fl.away = 0
    fl:Show()
    self:FillFlyout()
end

function Menu:FillFlyout()
    local fl, row = self.flyout, self.flyRow
    if not row or InCombatLockdown() then return end
    local list = Stones.ForContinent(row.continent.id, ns.db.showAll)
    fl.offset = math.min(fl.offset, math.max(0, #list - FLY_ROWS))
    fl.title:SetText(row.continent.name)
    local owned, total = Stones.Counts(row.continent.id)
    fl.count:SetText((ns.db.showAll and (owned .. " / " .. total) or tostring(owned)) .. " known")
    Pool(fl.rows, fl, FLY_W - 12, math.min(#list, FLY_ROWS), "ANCHOR_LEFT")
    for _, r in ipairs(fl.rows) do r:Hide() end
    local y = -30
    for i = 1, math.min(#list - fl.offset, FLY_ROWS) do
        local r = fl.rows[i]
        SetRow(r, list[fl.offset + i], false)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 6, y)
        y = y - ROW_H
    end
    if #list == 0 then
        fl.more:SetText(ns.db.showAll and "No stones here." or "You know no stones here yet.")
    elseif #list > FLY_ROWS then
        fl.more:SetText(string.format("%d–%d of %d  ·  scroll for more", fl.offset + 1,
            math.min(#list, fl.offset + FLY_ROWS), #list))
    else
        fl.more:SetText("")
    end
    fl.more:ClearAllPoints()
    fl.more:SetPoint("TOPLEFT", 10, y - 4)
    local height = -y + (fl.more:GetText() ~= "" and 22 or 6)
    fl:SetHeight(height)
    -- top aligned with the hovered row, kept on screen
    fl:ClearAllPoints()
    fl:SetPoint("TOPRIGHT", self.frame, "TOPLEFT", 2, row.y + 4)
    local bottom = fl:GetBottom()
    if bottom and bottom < 4 then
        fl:SetPoint("TOPRIGHT", self.frame, "TOPLEFT", 2, row.y + 4 + (4 - bottom))
    end
end

-- Open / close --------------------------------------------------------------------------------------------------

function Menu:Show()
    if InCombatLockdown() then
        ns.Notice("Retreat Plus can't open in combat")
        return
    end
    self:Create()
    local f = self.frame
    f:ClearAllPoints()
    local button = ns.MinimapButton.frame
    if button and button:IsShown() then
        f:SetPoint("TOPRIGHT", button, "BOTTOMLEFT", 4, 4)
    else
        f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -40, -220)
    end
    f:Show()
    self:Render()
end

function Menu:Hide()
    if self.frame and not InCombatLockdown() then self.frame:Hide() end
end

function Menu:Toggle()
    if self.frame and self.frame:IsShown() then self:Hide() else self:Show() end
end

function Menu:MarkDirty()
    if self.frame and self.frame:IsShown() then self.dirty = true end
end

-- secure buttons cannot be hidden once combat has started, so close everything as it starts
ns.On("PLAYER_REGEN_DISABLED", function() Menu:Hide() end)
for _, event in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "BAG_UPDATE", "STONES_CHANGED", "BAG_UPDATE_COOLDOWN" }) do
    ns.On(event, function() Menu:MarkDirty() end)
end
