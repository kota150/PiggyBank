-- Run with luajit tools/test_companion.lua from the repository root.
local function noop() end
local methods = {
    SetScript = function(self, key, fn) self[key] = fn end,
    SetShown = function(self, shown) self.shown = shown end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    IsVisible = function() return true end,
    SetText = function(self, text) self.text = text end,
    GetText = function(self) return self.text end,
    SetTexture = function(self, path) self.path = path end,
}
function CreateFrame()
    return setmetatable({}, { __index = function(_, k) return methods[k] or noop end })
end
methods.CreateTexture, methods.CreateFontString, methods.CreateLine = CreateFrame, CreateFrame, CreateFrame
Enum, StaticPopupDialogs, SlashCmdList = {}, {}, {}
DEFAULT_CHAT_FRAME = CreateFrame()
time, date = os.time, os.date
GetCoinTextureString = tostring
local ns = {}
for _, file in ipairs({"Locales.lua", "Companion.lua"}) do assert(loadfile(file))("PiggyBank", ns) end

-- Append assertions to the addon chunk to exercise its private handlers without
-- exporting any test hooks into the game.
local file = assert(io.open("PiggyBank.lua"))
local source = file:read("*a")
file:close()
assert(loadstring(source .. [=[
Refresh = function() ui.window.smash:Update(RankIcon(db.rank), whacks, db.broken) end
db = DEFAULTS
db.rank, db.scoldPopup = 1, false
ui.window = {}
BuildPiggyPage(ui.window, CreateFrame())
for i = 1, 4 do
    ui.window.moodIcon:SetMood(i)
    assert(ui.window.moodIcon.shown)
end
ui.window.moodIcon:SetMood(nil)
assert(not ui.window.moodIcon.shown)
local money = 10000000
GetMoney = function() return money end
lastMoney = money
local after, sleep
C_Timer = {
    After = function(_, fn) after = fn end,
    NewTimer = function(_, fn)
        sleep = { run = fn, Cancel = function(self) self.cancelled = true end }
        return sleep
    end,
}
local sounds = {}
PlaySound = function(id) table.insert(sounds, id); return true end
StaticPopup_Show = function() return true end
local popup = StaticPopupDialogs.PIGGYBANK_BREAK
local name = CreateFrame()
name:SetText("  Truf|fle  ")
SaveName(name)
assert(PiggyName() == "Truffle")
assert(mood == 4 and RankProgress() == 0)
FeedPiggy(55000)
assert(sounds[1] == 316745)
assert(db.rank == 2 and RankProgress() == .5 and mood == 1)
local old = sleep
local toast = Companion.toast
assert(toast.rank.text == RANKS[2][2])
toast:OnUpdate(.4)
assert(toast.shown and toast.coins[1].shown)
toast:OnUpdate(4)
assert(not toast.shown)
db.sound = false
local count = #sounds
FeedPiggy(945000)
assert(#sounds == count and db.rank == 5 and RankProgress() == 0)
assert(toast.shown and toast.rank.text == RANKS[5][2])
assert(old.cancelled)
money = money - 10
OnMoneyChanged()
assert(mood == 2)
money = db.savings - 1
OnMoneyChanged()
assert(mood == 3 and db.stats.raids == 1)
sleep.run()
assert(mood == 4)
money = money + 100
OnMoneyChanged()
assert(mood == 1 and db.savings == 1000009 and db.lifetime == 1000010)
local saved = db.savings
local function cracks(n)
    for line, stage in pairs(ui.window.smash.lines) do assert(line.shown == (stage <= n)) end
end
Whack(); cracks(1)
local first = after
Whack(); first(); cracks(2)
after(); cracks(0)
Whack(); Whack(); Whack(); cracks(3)
popup.OnHide(); cracks(0)
assert(not db.broken and db.savings == saved)
Whack(); Whack(); Whack()
popup.OnAccept(); popup.OnHide(); cracks(4)
assert(db.broken and db.savings == 0 and db.stats.smashedOut == saved)
local shards = ui.window.smash.shards
assert(shards.shown)
shards:OnUpdate(.15); shards:OnUpdate(.6)
assert(not shards.shown)
Whack(); cracks(0)
assert(not db.broken and PiggyName() == "Truffle" and db.rank == 5 and db.lifetime == 1000010)
name:SetText("   ")
SaveName(name)
assert(db.piggyName == nil and PiggyName() == L["Piggy"])
for i, row in ipairs(RANKS) do
    db.lifetime = row[1] * COPPER_PER_GOLD
    db.rank = RankFor(db.lifetime)
    assert(db.rank == i and RankProgress() == (i == #RANKS and 1 or 0))
end
assert(NextRankText() == L["Top rank!"])
db.sound = true
PlaySound = function(id) table.insert(sounds, id); return id == 379 end
Celebrate("Test fallback", true)
assert(sounds[#sounds - 1] == 316745 and sounds[#sounds] == 379)
print("Companion checks passed")
]=], "@PiggyBank.lua"))("PiggyBank", ns)
