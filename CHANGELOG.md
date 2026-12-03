# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-07

### Added

- **VGA Pong game** (`src/PongMain.jack`, class `Main`): `Switch_1`/`Switch_2` move the left paddle, `Switch_3`/`Switch_4` move the right paddle, and the two 7-segment digits show P1/P2 scores. The first player to 9 wins, the display freezes at `90` or `09`, and releasing all buttons then pressing any button starts a new match.
- `VGA_Sync.v` (640 × 480 @ ~59.5 Hz from the 25 MHz clock), `Pong_Display.v` (white paddle/ball sprites with no framebuffer), and `Pong_Engine.v` (ball physics, wall/paddle collisions, scoring, and game-over in hardware).
- `Debounce_Buttons.v`, a shared ~8 ms debounce for all four switches, plus the existing sticky press-event register at `0x6001` (`24577`); write `1`s to a bit to clear it.
- VGA 3-3-3 RGB pin assignments in `Go_Board_Constraints.pcf`.
- Memory-mapped Pong registers in `Hack_Memory.v`: `0x4001`/`0x4002` paddle Y positions, `0x4005` engine reset, `0x6002` VGA frame counter, `0x6003` packed score, and `0x6004` game-over flag.
- Bundled VM translator (`VMTranslator.sh` wrapping `tools/VMTranslator.py`) implementing the full VM instruction set, since the stock Nand2Tetris tool suite does not include one.
- `make upload` target that waits for `hack.bin` to change and then flashes it with `iceprog`.

### Changed

- `src/Main.jack` now points to `src/PongMain.jack`; the earlier counter/button demo is preserved as `src/ScoreboardMain.jack` (also class `Main`) and can be selected by repointing the symlink.
- `src/ScoreboardMain.jack` uses `Switch_1`/`Switch_2` to step the displayed counter up/down (wrapping at 256), shows the four pushbuttons on the LEDs, and no longer free-runs.
- Press events remain edge-triggered from the hardware latch, so a quick tap is captured exactly once and holding a switch does not auto-repeat; `0x6000` still provides debounced live levels for continuous paddle control.
- `0x6000` now returns the debounced button levels instead of the raw pin levels.
- Program ROM expanded from 2,048 to 3,072 × 16-bit words (12 EBR blocks); data RAM still uses 4, so all 16 EBR blocks are now allocated.
- `Hack_Top.v` now uses a 2-bit clock divider (~6.25 MHz CPU tick) so the ~2,500-instruction Pong controller keeps up with the 60 Hz frame loop.
- End-to-end build verified: `make` produces `program.hack` (2,515 / 3,072 instructions) and `hack.bin`, using 16 / 16 EBR blocks and 1,170 / 1,280 logic cells, with nextpnr timing passing at ~50 MHz against the 25 MHz clock.

### Fixed

- After a goal, the ball is now served toward the player who conceded, so scoring alternates instead of repeatedly favoring one side.
- On a win, the losing digit is blanked to zero so the 7-segment display shows `90` or `09` as specified.

## [0.1.0] - 2026-12-03

### Added

- Hack CPU (`Hack_CPU.v`), ALU (`Hack_ALU.v`), 2,048 × 16-bit program ROM (`Hack_ROM.v`), and 1,024 × 16-bit data RAM (`Hack_Memory.v`) targeting the Lattice iCE40 HX1K in the `vq100` package.
- Memory-mapped I/O: write-only display register at `0x4000` (two 7-segment digits and four LEDs) and read-only pushbutton register at `0x6000` (`Switch_1`–`Switch_4`).
- `src/Main.jack` demo that reads the buttons and drives the 7-segment display and LEDs.
- Lightweight OS in `os/` (`Sys.init`, `Memory.peek`, `Memory.poke`) sized to stay within the 2,048-instruction ROM limit.
- End-to-end build pipeline in `Makefile`: Jack → VM → Hack assembly → `.hack` → yosys → nextpnr-ice40 → icepack, producing `hack.bin`.
- Devcontainer definition with the Nand2Tetris toolchain, yosys, nextpnr, and icestorm.
