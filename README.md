# House Always Lose

At Goldenrod's **Game Corner**, the house always loses. The slot machines line
up three 7s for the **300-coin jackpot on every spin**, and **Card Flip** turns
over a card that always matches the square you bet. You still pay to play — you
just stop losing.

![Pulling the slots and hitting three 7s every time at the Goldenrod Game Corner](docs/house-always-lose.gif)

*The persona: **the fixer who got to the machines first.** Nothing on screen is
faked — the reels really stop on three 7s, the card you flip really is a match —
the odds behind them are simply yours now.*

## What it changes

**Slots (RIG SLOTS, on by default):** every spin stops on three 7s down the
middle row and pays 300 coins, on any machine and at any bet. The reels spin and
land honestly, the seven fanfare plays, and the payout counts out as always.

**Card Flip (RIG CARD FLIP, on by default):** the card you turn over always
matches the square you bet, at the best rate that square pays — an exact-card
square lands its **72**, a Pokémon or level square its **6 / 9 / 12 / 18**. The
face-up card genuinely satisfies the square.

**Untouched:**

- the bet you pay — coins still leave the case each spin or hand; you always win
  them back and more, but the game is not free
- the reels and the face-up card, which show the real winning result
- the 9999-coin case cap, the payout animation, the fanfares, and every other
  Game Corner screen
- the four Card Flip corner squares no card can ever win (a Pokémon pair crossed
  with a level pair) — there is nothing to force there, so they are left exactly
  as the cart deals them. Bet any other square and you win.

## Why it's a clean rig, not a payout hack

Both games decide their outcome in **pure functions the screen calls by name**
(`src/ui/gen2/SlotMachine.lua`, `src/ui/gen2/CardFlip.lua`). This mod replaces
only those, so the animation, the coin case and the bet are the cart's own.

The slot machine is *already* rigged — against you. Every spin rolls a weighted
bias symbol and the reels are manipulated toward it, or, on ~81% of spins, away
from every match; reel 3 has three near-miss "theatres" that only pay when the
bias was a 7 and otherwise steer the reel onto a guaranteed loss. The jackpot is
three 7s on the middle row, and the middle row is bought at every bet, so the
whole rig is: stop each reel on its middle-7 slot, switch the reel-2 tease off,
and force reel 3 to a plain stop so no theatre can hijack it. The screen's own
`matchAll` then reads three 7s and pays 300 — exactly as if you had earned it.
*(Verified: 200k rigged spins, every one a 300-coin seven.)*

Card Flip is a mathematically fair game whose only losing squares are the four
impossible corners. The rig swaps the dealt card for the highest-paying card the
bet square accepts, so the card shown is a real match.

Both toggles read live, so turning one off in the options pane restores that
game to the cart's real odds with no reload.

## Install

**[Download the latest `house_always_lose-*.zip` from Releases](https://github.com/jramiresbrito/house-always-lose/releases/latest)**

Then, in Gen1Recomp:

1. Open the **mods** tab (the jigsaw-piece button, or press `F10`).
2. Click **Import mod .zip** and pick the file — or **drop the .zip onto the
   launcher window**.
3. Tick **Enable for** Gold.
4. Start the game and visit the Game Corner in Goldenrod City.

### Options

**MOD OPTIONS → House Always Lose**

| Setting | Default | |
|---|---|---|
| RIG SLOTS | **ON** | every spin lines up three 7s for the 300-coin jackpot |
| RIG CARD FLIP | **ON** | the card always matches the square you bet |

### Updating

**MODS → Check for updates** finds new releases on its own.

### Installing from source

Copy this folder into your game's `mods/` folder as `mods/house_always_lose`,
then enable it in the mods tab. The folder name must match the manifest `id`.

## Compatibility

- Engine: Gen1Recomp, mod API 2.
- Games: **Gold only** (the Game Corner, its slots and Card Flip are Gen 2;
  Silver/Crystal share them but are not yet verified here).
- Dependencies: none.
- Permissions: `engine_internals` — it requires the two Game Corner screen
  modules to replace their outcome functions. It patches no engine file on disk.

## A note on fairness

This is a cheat by design. The coin case fills to its 9999 cap in about 34
jackpots, so once you have the coins you want, turn a game's toggle off (or
disable the mod) and the real odds come straight back.

## Tests

The suite stands in each screen module and proves the replacements force a win
when the toggle is on and delegate to the cart's own function when it is off. No
engine source, any Lua 5.1+:

```sh
lua tests/house_always_lose_test.lua
```

## License

MIT — see [LICENSE](LICENSE).
