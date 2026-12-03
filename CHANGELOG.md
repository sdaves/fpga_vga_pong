# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- `src/Main.jack` now uses `Switch_1` to step the displayed counter up and `Switch_2` to step it down (wrapping at 256), shows the four pushbuttons on the LEDs, and no longer free-runs.
- Renamed the demo source to `src/ScoreboardMain.jack` and made `src/Main.jack` a symlink to it; the build compiles the `Main.jack` symlink so the class stays `Main` and `Sys.init` is unchanged.
- Button handling is now edge-triggered from hardware-latched press events instead of polling live levels, so a quick tap is counted exactly once and holding a switch no longer auto-repeats.
- Changed `Hack_Top.v` to an 8-bit clock divider (~97.7 kHz CPU tick) so captured presses are serviced in under 50 ms.

### Added

- `Debounce_Switch.v` (~10 ms debounce per button) and a sticky press-event register at `0x6001` (`24577`) in `Hack_Memory.v`; write `1`s to a bit to clear it, and `Switch_3`/`Switch_4` events are latched but ignored by the demo.
- Bundled VM translator (`VMTranslator.sh` wrapping `tools/VMTranslator.py`) implementing the full VM instruction set, since the stock Nand2Tetris tool suite does not include one.
- End-to-end build verified: `make` produces `program.hack` (1,115 / 2,048 instructions) and `hack.bin`, fitting in 12 / 16 EBR blocks.
- `make upload` target that waits for `hack.bin` to change and then flashes it with `iceprog`.

## [0.1.0] - 2026-12-03

### Added

- Hack CPU (`Hack_CPU.v`), ALU (`Hack_ALU.v`), 2,048 × 16-bit program ROM (`Hack_ROM.v`), and 1,024 × 16-bit data RAM (`Hack_Memory.v`) targeting the Lattice iCE40 HX1K in the `vq100` package.
- Memory-mapped I/O: write-only display register at `0x4000` (two 7-segment digits and four LEDs) and read-only pushbutton register at `0x6000` (`Switch_1`–`Switch_4`).
- `src/Main.jack` demo that reads the buttons and drives the 7-segment display and LEDs.
- Lightweight OS in `os/` (`Sys.init`, `Memory.peek`, `Memory.poke`) sized to stay within the 2,048-instruction ROM limit.
- End-to-end build pipeline in `Makefile`: Jack → VM → Hack assembly → `.hack` → yosys → nextpnr-ice40 → icepack, producing `hack.bin`.
- Devcontainer definition with the Nand2Tetris toolchain, yosys, nextpnr, and icestorm.
