-- Portrait effects. Frames and particles are reused, and only animate while visible.
local _, ns = ...
local Companion = {}
ns.Companion = Companion

local function Texture(parent, layer, size, path)
    local t = parent:CreateTexture(nil, layer)
    t:SetSize(size, size)
    if path then t:SetTexture(path) end
    return t
end

function Companion.MoodIcon(parent, size)
    local icon = Texture(parent, "OVERLAY", size, "Interface\\AddOns\\PiggyBank\\Art\\Moods.tga")
    function icon:SetMood(index)
        self:SetShown(index ~= nil)
        if not index then return end
        local x, y = (index - 1) % 2 / 2, math.floor((index - 1) / 2) / 2
        self:SetTexCoord(x + .01, x + .49, y + .01, y + .49)
    end
    return icon
end

local function CreateToast()
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    f:SetSize(308, 84)
    f:SetFrameStrata("DIALOG")
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 172)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(.09, .045, .025, .95)
    f:SetBackdropBorderColor(1, .78, .23)
    f.glow = Texture(f, "BORDER", 138, "Interface\\Cooldown\\star4")
    f.glow:SetPoint("LEFT", -25, 0)
    f.glow:SetBlendMode("ADD")
    f.glow:SetVertexColor(1, .65, .08)
    f.face = Texture(f, "ARTWORK", 64)
    f.face:SetPoint("LEFT", 12, 0)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("TOPLEFT", 90, -17)
    f.rank = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    f.rank:SetPoint("TOPLEFT", 90, -36)
    f.rank:SetWidth(208)
    f.rank:SetJustifyH("LEFT")
    f.coins = {}
    for i = 1, 14 do
        f.coins[i] = Texture(f, "OVERLAY", 12 + i % 3 * 3, "Interface\\MoneyFrame\\UI-GoldIcon")
    end
    f:SetScript("OnUpdate", function(self, dt)
        self.elapsed = self.elapsed + dt
        local t = self.elapsed
        if t >= 3.6 then self:Hide() return end
        self:SetAlpha(math.min(1, t * 6, (3.6 - t) * 2))
        local size = 64 * math.min(1, .4 + t * 2.5) + 6 * math.sin(math.min(1, t * 2) * math.pi)
        self.face:SetSize(size, size)
        self.glow:SetRotation(t * 2)
        self.glow:SetAlpha(.75 + .25 * math.sin(t * 7))
        for i, coin in ipairs(self.coins) do
            local age = t - (i - 1) * .085
            coin:SetShown(age >= 0 and age < 1)
            if age >= 0 and age < 1 then
                coin:SetPoint("CENTER", self, "TOPLEFT", (i * 113) % 306, 34 - 164 * age * age)
                coin:SetAlpha(1 - age * age)
                coin:SetRotation(age * 5)
            end
        end
    end)
    return f
end

function Companion.RankUp(icon, title, rank)
    local f = Companion.toast or CreateToast()
    Companion.toast = f
    f.elapsed = 0
    f:SetAlpha(0)
    f.face:SetTexture(icon)
    f.title:SetText(title)
    f.rank:SetText(rank)
    f:Show()
end

-- Each branch runs from the previous fracture to another edge of the portrait.
local cracks = {
    { 0, 49, 17, 38, 14, 32, 30, 29 },
    { 30, 29, 36, 41, 43, 39, 51, 56 },
    { 30, 29, 27, 21, 35, 14, 31, 0 },
    { 30, 29, 40, 25, 46, 29, 56, 18 },
}

function Companion.SmashPortrait(page)
    local f = CreateFrame("Frame", nil, page)
    f:SetSize(56, 56)
    f.face = Texture(f, "ARTWORK", 56)
    f.face:SetAllPoints()
    f.lines = {}
    for stage, points in ipairs(cracks) do
        for j = 1, #points - 2, 2 do
            for layer = 0, 1 do
                local line = f:CreateLine(nil, "OVERLAY", nil, layer)
                line:SetStartPoint("BOTTOMLEFT", f, points[j], points[j+1])
                line:SetEndPoint("BOTTOMLEFT", f, points[j+2], points[j+3])
                line:SetThickness(layer == 0 and 4 or 2)
                if layer == 0 then line:SetColorTexture(1, .88, .64)
                else line:SetColorTexture(.1, .04, .03) end
                f.lines[line] = stage
            end
        end
    end
    f.shards = CreateFrame("Frame", nil, f)
    f.shards:SetAllPoints()
    f.shards:Hide()
    f.bits = {}
    for i = 0, 15 do
        local x, y = i % 4, math.floor(i / 4)
        local bit = Texture(f.shards, "ARTWORK", 14)
        bit:SetTexCoord(x / 4, (x + 1) / 4, y / 4, (y + 1) / 4)
        f.bits[i] = bit
    end
    f.shards:SetScript("OnUpdate", function(self, dt)
        self.elapsed = self.elapsed + dt
        local t = self.elapsed
        if t >= .65 then self:Hide() return end
        self:SetAlpha(1 - t / .65)
        for i, bit in pairs(f.bits) do
            local x, y = i % 4 - 1.5, 1.5 - math.floor(i / 4)
            bit:SetPoint("CENTER", self, "CENTER", x * (14 + 60*t), y * (14 + 46*t) + 80*t - 300*t*t)
        end
    end)
    function f:Update(icon, stage, broken)
        self.face:SetTexture(icon)
        self.face:SetDesaturated(broken)
        self.face:SetAlpha(broken and .45 or 1)
        for line, n in pairs(self.lines) do line:SetShown(broken or stage >= n) end
        if not broken then self.shards:Hide() end
    end
    function f:Shatter(icon)
        if not self:IsVisible() then return end
        for _, bit in pairs(self.bits) do bit:SetTexture(icon) end
        self.shards.elapsed = 0
        self.shards:SetAlpha(0)
        self.shards:Show()
    end
    return f
end
