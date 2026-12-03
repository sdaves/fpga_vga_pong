# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- `src/Main.jack` now uses `Switch_1` to step the displayed counter up and `Switch_2` to step it down (wrapping at 256), shows the four pushbuttons on the LEDs, and no longer free-runs.
- Button checks now test individual bits, so presses still register when several switches are held; `Switch_1` takes priority when both are down.
- Removed the main-loop delay and changed `Hack_Top.v` to a 12-bit clock divider (~6.1 kHz CPU tick) so buttons are polled several times per second instead of once every ~53 seconds.

### Fixed

- Inverted the Go Board switch inputs in `Hack_Memory.v`; the onboard buttons are active-low, so the memory-mapped button register previously reported pressed buttons as `0`.

### Added

- Bundled VM translator (`VMTranslator.sh` wrapping `tools/VMTranslator.py`) implementing the full VM instruction set, since the stock Nand2Tetris tool suite does not include one.
- End-to-end build verified: `make` produces `program.hack` (660 / 2,048 instructions) and `hack.bin`, fitting in 12 / 16 EBR blocks.
- `make upload` target that waits for `hack.bin` to change and then flashes it with `iceprog`.

## [0.1.0] - 2026-12-03

### Added

- Hack CPU (`Hack_CPU.v`), ALU (`Hack_ALU.v`), 2,048 × 16-bit program ROM (`Hack_ROM.v`), and 1,024 × 16-bit data RAM (`Hack_Memory.v`) targeting the Lattice iCE40 HX1K in the `vq100` package.
- Memory-mapped I/O: write-only display register at `0x4000` (two 7-segment digits and four LEDs) and read-only pushbutton register at `0x6000` (`Switch_1`–`Switch_4`).
- `src/Main.jack` demo that reads the buttons and drives the 7-segment display and LEDs.
- Lightweight OS in `os/` (`Sys.init`, `Memory.peek`, `Memory.poke`) sized to stay within the 2,048-instruction ROM limit.
- End-to-end build pipeline in `Makefile`: Jack → VM → Hack assembly → `.hack` → yosys → nextpnr-ice40 → icepack, producing `hack.bin`.
- Devcontainer definition with the Nand2Tetris toolchain, yosys, nextpnr, and icestorm.
