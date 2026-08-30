# Changelog

All notable changes to this project are documented here. The format is based
on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-08-30

### Added

- **RIG SLOTS** (on by default): every slot spin stops on three 7s down the
  middle row and pays the 300-coin jackpot, on any machine and at any bet, by
  forcing each reel's stop, switching the reel-2 tease off and forcing reel 3 to
  a plain stop so no near-miss theatre can steer it onto a loss.
- **RIG CARD FLIP** (on by default): the card turned over always matches the
  square you bet, at the best rate that square pays (up to the 72-coin exact
  card). The four impossible corner squares are left exactly as the cart deals
  them.
- Both toggles read live and delegate to the cart's own outcome functions when
  off, so the real odds return with no reload. The bet, the reels, the face-up
  card, the coin-case cap and every payout animation are untouched.

[0.1.0]: https://github.com/jramiresbrito/rigged-game-corner/releases/tag/v0.1.0
