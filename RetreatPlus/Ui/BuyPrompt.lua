-- Buy prompt: confirms buying a stone with Bazaar Tokens from the Vanity collection (like the Advancement Plus
-- Vanity tab), with "send it to my bags right after buying".
local _, ns = ...
local T = ns.Theme
local Stones = ns.Stones
local Prompt = {}
ns.BuyPrompt = Prompt

local VANITY_PINK = { 1, 0.42, 0.84 }

function Prompt:Create()
    if self.frame then return end
    local f = CreateFrame("Frame", "RetreatPlusBuyPrompt", UIParent)
    T.Paint(f, T.c.surface, T.c.border2, "round")
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetSize(340, 230)
    f:SetPoint("CENTER", 0, 80)
    f:EnableMouse(true)
    f:Hide()
    tinsert(UISpecialFrames, "RetreatPlusBuyPrompt")
    self.frame = f

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetSize(40, 40)
    f.icon:SetPoint("TOPLEFT", 18, -18)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.name = T.Text(f, 14, VANITY_PINK, T.font.bold)
    f.name:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 12, -2)
    f.name:SetPoint("RIGHT", -16, 0)
    f.sub = T.Text(f, 11, T.c.muted, T.font.body)
    f.sub:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 0, -4)
    f.sub:SetPoint("RIGHT", -16, 0)

    local price = T.Panel(f, T.c.deep, T.c.border, 1)
    price:SetPoint("TOPLEFT", 18, -74)
    price:SetPoint("TOPRIGHT", -18, -74)
    price:SetHeight(36)
    local pl = T.Text(price, 12, T.c.light, T.font.body)
    pl:SetPoint("LEFT", 12, 0)
    pl:SetText("Price")
    f.price = T.Text(price, 14, T.c.added, T.font.bold)
    f.price:SetPoint("RIGHT", -12, 0)

    f.after = T.Text(f, 12, T.c.muted, T.font.body)
    f.after:SetPoint("TOPLEFT", 18, -122)
    f.after:SetPoint("RIGHT", -18, 0)

    f.send = T.Check(f, "Send it to my bags right after buying")
    f.send:SetPoint("TOPLEFT", 18, -148)
    f.send.onChange = function(on) ns.db.sendToBags = on end

    f.buy = T.Button(f, 96, 34, "Buy", "primary")
    f.buy:SetPoint("BOTTOMRIGHT", -18, 18)
    f.buy:SetScript("OnClick", function() Prompt:Confirm() end)
    f.cancel = T.Button(f, 90, 34, "Cancel", "secondary")
    f.cancel:SetPoint("RIGHT", f.buy, "LEFT", -8, 0)
    f.cancel:SetScript("OnClick", function() f:Hide() end)
end

function Prompt:Open(e)
    self:Create()
    local f = self.frame
    self.entry = e
    local tokens = Stones.Tokens()
    f.icon:SetTexture(GetItemIcon and GetItemIcon(e.vanity) or "Interface\\Icons\\INV_Misc_Rune_01")
    f.name:SetText("Stone of Retreat: " .. e.name)
    f.sub:SetText((e.continent == 0 and "Eastern Kingdoms" or "Kalimdor") .. "  ·  teaches the teleport when you use it")
    f.price:SetText(e.price .. " Bazaar Tokens")
    local enough = tokens >= e.price
    if enough then
        f.after:SetText("You have " .. tokens .. " Bazaar Tokens; " .. (tokens - e.price) .. " left after buying.")
        T.SetTextColor(f.after, T.c.muted)
    else
        f.after:SetText("You need " .. (e.price - tokens) .. " more Bazaar Tokens.")
        T.SetTextColor(f.after, T.c.danger)
    end
    f.send:SetChecked(ns.db.sendToBags ~= false)
    T.SetButtonEnabled(f.buy, enough and not Stones.PurchaseInProgress())
    f:Show()
end

function Prompt:Confirm()
    local e = self.entry
    self.frame:Hide()
    if not e then return end
    if Stones.Buy(e, ns.db.sendToBags ~= false) then
        ns.Notice("Buying Stone of Retreat: " .. e.name .. "...", 0.78, 0.79, 0.8)
    else
        ns.Notice("Stone of Retreat: " .. e.name .. " can't be bought right now")
    end
end
