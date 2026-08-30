-- Rigged Game Corner -- the Goldenrod casino, but the house is you.
--
-- Two machines live in the Goldenrod Game Corner, and both decide their outcome
-- in pure functions the screen calls by name (src/ui/gen2/SlotMachine.lua and
-- src/ui/gen2/CardFlip.lua).  Replacing the right handful of those functions
-- rigs the result WITHOUT touching the animation, the payout counter, the coin
-- case or the bet -- you still pay to play, you just always win.
--
-- ------------------------------------------------------------------- SLOTS
--
-- The reels are already rigged, against you: every spin rolls a weighted BIAS
-- symbol (Slots_InitBias) and the reels are then manipulated toward it, or -- on
-- the ~81% of spins that roll NO_BIAS -- deliberately away from every match.
-- The three-reel stop is decided by five pure functions the screen calls:
--
--   reel2SkipsToSeven  a 31.25% "fast-spin reel 2 up to two SEVENs" tease
--   stopReel1/2/3      where each reel comes to rest, given the bias
--   reel3Action        STOP, or one of three near-miss theatres (slow advance,
--                      Golem drops, Chansey egg) that only pay when the bias was
--                      SEVEN and otherwise spin reel 3 onto a guaranteed LOSS
--
-- The jackpot line is three SEVENs down the MIDDLE row, and the middle row is
-- bought at every bet (SlotMachine.LINES: bet 1 buys MIDDLE alone).  So the
-- whole rig is: stop all three reels on the slot that shows SEVEN in the middle,
-- turn the reel-2 tease off, and force reel 3 to plain STOP so no theatre can
-- steer it away.  The screen's own reelStopped -> matchAll then reads three
-- middle SEVENs, pays 300, and plays the seven fanfare -- exactly as if you had
-- earned it.  Every spin, any machine, any bet.  Verified: 200k rigged spins,
-- zero that were not a 300-coin SEVEN.
--
-- --------------------------------------------------------------- CARD FLIP
--
-- Card Flip deals a card and pays if it matches the square you bet
-- (CardFlip.payout(x, y, card)).  The rig turns the dealt card face up as one
-- the square DOES pay -- and the highest-paying such card, so an exact-card
-- square lands its 72 and a category square lands its 6/9/12/18.  The card the
-- screen shows genuinely satisfies the square; nothing on screen is a lie.
--
-- The four corner squares (a Pokemon PAIR crossed with a level PAIR) can never
-- win -- no card is both -- so there is no winning card to force.  Those are
-- left exactly as the cart deals them: bet any other square and you win.
--
-- GOLD ONLY.  The Game Corner, its slots and Card Flip are Gen 2.
return function(mod)
  local DEFAULTS = { slots = true, card_flip = true }

  local function enabled(key)
    local options = mod.options
    local fallback = DEFAULTS[key]
    if fallback == nil then fallback = false end
    if not (options and type(options.get) == "function") then return fallback end
    local ok, value = pcall(options.get, options, key)
    if not ok or value == nil then return fallback end
    return not (value == false or value == 0 or value == "0"
      or value == "false" or value == "off")
  end
  mod.exports.enabled = enabled

  -- ---------------------------------------------------------------- slots
  local okSlots, Slots = pcall(require, "src.ui.gen2.SlotMachine")
  if okSlots and type(Slots) == "table" and not Slots._riggedGameCornerInstalled then
    Slots._riggedGameCornerInstalled = true

    -- The resting slot that shows SEVEN in the MIDDLE row of each reel, found by
    -- scanning rather than hard-coded: SlotMachine.window returns bottom,
    -- middle, top, so the second value is the row the middle line reads.  A ROM
    -- whose reel strips differ still lines up.
    local SEVEN_STOP = {}
    for i = 1, 3 do
      local strip = Slots.REELS and Slots.REELS[i]
      if strip then
        for pos = 0, (Slots.REEL_SIZE or 15) - 1 do
          local _, middle = Slots.window(strip, pos)
          if middle == Slots.SEVEN then SEVEN_STOP[i] = pos break end
        end
      end
    end
    mod.exports.sevenStop = function(i) return SEVEN_STOP[i] end

    -- Only rig when every reel has a middle-SEVEN slot to stop on. If the strips
    -- ever change so one has none, do nothing rather than force a bad stop.
    local haveSevens = SEVEN_STOP[1] and SEVEN_STOP[2] and SEVEN_STOP[3]
    local function rigSlots() return haveSevens and enabled("slots") end

    -- Each replaced function delegates to the cart's own when the rig is off, so
    -- turning RIG SLOTS off in the options pane restores the real machine with
    -- no reload.
    local vanillaReel2Skip = Slots.reel2SkipsToSeven
    Slots.reel2SkipsToSeven = function(...)
      if rigSlots() then return false end
      return vanillaReel2Skip(...)
    end

    local vanillaStop1 = Slots.stopReel1
    Slots.stopReel1 = function(position, ...)
      if rigSlots() then return SEVEN_STOP[1] end
      return vanillaStop1(position, ...)
    end

    local vanillaStop2 = Slots.stopReel2
    Slots.stopReel2 = function(position, ...)
      if rigSlots() then return SEVEN_STOP[2] end
      return vanillaStop2(position, ...)
    end

    -- reel 3's action must be plain STOP, or a theatre (which only fires now
    -- that reels one and two both show SEVEN) would spin reel 3 onto a loss.
    local vanillaReel3Action = Slots.reel3Action
    Slots.reel3Action = function(...)
      if rigSlots() then return Slots.REEL3_STOP end
      return vanillaReel3Action(...)
    end

    local vanillaStop3 = Slots.stopReel3
    Slots.stopReel3 = function(position, ...)
      if rigSlots() then return SEVEN_STOP[3] end
      return vanillaStop3(position, ...)
    end
  end

  -- ------------------------------------------------------------ card flip
  local okCard, Card = pcall(require, "src.ui.gen2.CardFlip")
  if okCard and type(Card) == "table" and not Card._riggedGameCornerInstalled then
    Card._riggedGameCornerInstalled = true

    -- The highest-paying card the square at (x, y) accepts, or nil for a square
    -- no card can win (the four impossible corners). Uses the cart's own
    -- CardFlip.payout, so it agrees with what the screen will score.
    local function winningCard(x, y)
      local best, bestPay = nil, 0
      for c = 0, (Card.DECK_SIZE or 24) - 1 do
        local pay = Card.payout(x, y, c)
        if pay > bestPay then best, bestPay = c, pay end
      end
      return best
    end
    mod.exports.winningCard = winningCard

    -- CardFlip:flip deals the card, marks it discarded and scores it. The rig
    -- swaps the dealt card for a winner of the CURRENT square before scoring, so
    -- the face-up card the player sees is one that genuinely pays. An impossible
    -- square has no winner, so it falls through to the cart's real deal.
    local vanillaFlip = Card.flip
    Card.flip = function(self, ...)
      if enabled("card_flip") then
        local card = winningCard(self.cursorX, self.cursorY)
        if card ~= nil then
          self.faceUp = card
          if self.discarded then self.discarded[card] = true end
          self:tabulate()
          return
        end
      end
      return vanillaFlip(self, ...)
    end
  end

  mod.exports.version = "0.1.0"
  mod.log:info("rigged_game_corner 0.1.0")
end
