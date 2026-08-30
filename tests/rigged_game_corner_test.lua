-- Headless tests for Rigged Game Corner.
--
-- The mod replaces a handful of pure functions on the two Game Corner screen
-- modules, so the suite stands in just enough of each -- SlotMachine.window and
-- its reel strips, CardFlip.payout and a board with one impossible square -- and
-- proves the replacements force a win when the toggle is on and delegate to the
-- cart's own function when it is off. No engine source, any Lua 5.1+:
--
--   lua tests/rigged_game_corner_test.lua
local MOD_DIR = os.getenv("RIGGED_GAME_CORNER_DIR") or "."

local fails = 0
local function check(name, ok, extra)
  print((ok and "PASS  " or "FAIL  ") .. name .. (extra and ("  -- " .. tostring(extra)) or ""))
  if not ok then fails = fails + 1 end
end

-- ---- stand-in SlotMachine -------------------------------------------------
local SEVEN, FILLER = 0, 9
-- window(strip, pos) mirrors SlotMachine.window: pos 0 reads as 15, then dec and
-- mask, returning bottom, middle, top. An 18-entry strip lets pos 0..14 index
-- a+3 safely. SEVEN sits at index 2, so pos 1 shows SEVEN in the MIDDLE row.
local function makeStrip()
  local s = {}
  for i = 1, 18 do s[i] = FILLER end
  s[2] = SEVEN
  return s
end
local Slots = {
  SEVEN = SEVEN, REEL_SIZE = 15, REEL3_STOP = "STOP",
  REELS = { makeStrip(), makeStrip(), makeStrip() },
}
function Slots.window(strip, pos)
  local a = pos
  if a == 0 then a = 15 end
  a = (a - 1) % 16
  return strip[a + 1], strip[a + 2], strip[a + 3]
end
-- vanilla implementations return sentinels so delegation is observable.
function Slots.reel2SkipsToSeven() return "VSKIP" end
function Slots.stopReel1() return "V1" end
function Slots.stopReel2() return "V2" end
function Slots.reel3Action() return "VACTION" end
function Slots.stopReel3() return "V3" end

-- ---- stand-in CardFlip ----------------------------------------------------
-- A tiny board: (0,0) is impossible (no card pays), (2,2) is an exact-card
-- square paying 72 only for card 5, (5,1) is a category square paying 12 for
-- any card whose value mod 4 is 3 (four matching cards, so winningCard must
-- pick one of them -- the max-payout tie is fine).
local Card = { DECK_SIZE = 24 }
function Card.payout(x, y, card)
  if x == 2 and y == 2 then return card == 5 and 72 or 0 end
  if x == 5 and y == 1 then return (card % 4 == 3) and 12 or 0 end
  return 0 -- everything else, including (0,0), is impossible here
end
function Card.flip(self) self._vanillaFlipped = true; self.phase = "vanilla" end
function Card.tabulate(self) self.phase = "tabulated"; self._scored = self.faceUp end

-- ---- load the mod ---------------------------------------------------------
local loaded = {
  ["src.ui.gen2.SlotMachine"] = Slots,
  ["src.ui.gen2.CardFlip"] = Card,
}
local realRequire = require
local function fakeRequire(n) return loaded[n] or realRequire(n) end

local settings = { slots = true, card_flip = true }
local mod = {
  exports = {},
  log = { info = function() end },
  options = { get = function(_, k) return settings[k] end },
}

local src = assert(io.open(MOD_DIR .. "/main.lua")):read("*a")
local env = setmetatable({ require = fakeRequire }, { __index = _G })
local chunk
if setfenv then chunk = assert(loadstring(src, "main.lua")); setfenv(chunk, env)
else chunk = assert(load(src, "main.lua", "t", env)) end
chunk()(mod)
local E = mod.exports

check("the mod loads and exposes its helpers",
  type(E.enabled) == "function" and type(E.sevenStop) == "function"
  and type(E.winningCard) == "function")

-- ---- slots: the middle-seven stop -----------------------------------------
for i = 1, 3 do
  local pos = E.sevenStop(i)
  local _, middle = Slots.window(Slots.REELS[i], pos)
  check("reel " .. i .. " has a middle-SEVEN rest slot", middle == SEVEN, pos)
end

-- ---- slots rigged: every reel forced to its seven, no tease, plain stop ----
settings.slots = true
check("RIG SLOTS forces reel 1 onto its seven", Slots.stopReel1(3) == E.sevenStop(1))
check("  reel 2 onto its seven", Slots.stopReel2(3) == E.sevenStop(2))
check("  reel 3 onto its seven", Slots.stopReel3(3) == E.sevenStop(3))
check("  the reel-2 skip-to-seven tease is turned off",
  Slots.reel2SkipsToSeven() == false)
check("  and reel 3 is plain STOP, so no theatre hijacks it",
  Slots.reel3Action() == Slots.REEL3_STOP)
-- the three forced stops really do show SEVEN on the middle line
local allSeven = true
for i = 1, 3 do
  local stop = ({ Slots.stopReel1, Slots.stopReel2, Slots.stopReel3 })[i]()
  local _, middle = Slots.window(Slots.REELS[i], stop)
  if middle ~= SEVEN then allSeven = false end
end
check("  so all three middles line up SEVEN -> the 300 jackpot", allSeven)

-- ---- slots off: the cart's own functions come back ------------------------
settings.slots = false
check("RIG SLOTS off restores the cart's reel 1", Slots.stopReel1() == "V1")
check("  reel 2", Slots.stopReel2() == "V2")
check("  reel 3", Slots.stopReel3() == "V3")
check("  the tease", Slots.reel2SkipsToSeven() == "VSKIP")
check("  and the reel-3 action", Slots.reel3Action() == "VACTION")
settings.slots = true

-- ---- card flip: the winning card ------------------------------------------
check("an exact-card square resolves to its 72-coin card", E.winningCard(2, 2) == 5)
local catCard = E.winningCard(5, 1)
check("a category square resolves to a card it pays on",
  catCard ~= nil and Card.payout(5, 1, catCard) == 12, tostring(catCard))
check("an impossible square resolves to no card at all", E.winningCard(0, 0) == nil)

-- Screen instances resolve methods through a metatable (__index = CardFlip), so
-- self:tabulate() reaches the class. The stand-in hands mirror that.
local function instance(t) return setmetatable(t, { __index = Card }) end

settings.card_flip = true
local hand = instance({ cursorX = 2, cursorY = 2, discarded = {} })
Card.flip(hand)
check("RIG CARD FLIP turns over the winning card", hand.faceUp == 5)
check("  marks it discarded", hand.discarded[5] == true)
check("  scores it as a win", hand.phase == "tabulated"
  and Card.payout(2, 2, hand.faceUp) == 72)
check("  and does NOT fall through to the cart's deal", hand._vanillaFlipped == nil)

-- an impossible square has no winner, so the cart's real deal runs
local corner = instance({ cursorX = 0, cursorY = 0, discarded = {} })
Card.flip(corner)
check("an impossible square falls through to the cart", corner._vanillaFlipped == true)

-- ---- card flip off: the cart deals -----------------------------------------
settings.card_flip = false
local straight = instance({ cursorX = 2, cursorY = 2, discarded = {} })
Card.flip(straight)
check("RIG CARD FLIP off plays Card Flip straight", straight._vanillaFlipped == true)
settings.card_flip = true

-- ---- defaults --------------------------------------------------------------
local schema = assert(loadfile(MOD_DIR .. "/options.lua"))()
local keys = {}
for _, row in ipairs(schema) do keys[row.key] = row end
check("RIG SLOTS defaults ON", keys.slots.default == true)
check("RIG CARD FLIP defaults ON", keys.card_flip.default == true)
for key in pairs(keys) do
  check("  " .. key .. " is a switch the mod consults",
    (key == "slots" or key == "card_flip"), key)
end

print(fails == 0 and "\nALL PASS" or ("\n" .. fails .. " FAILED"))
return fails
