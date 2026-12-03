# AGENTS.md — Nand2Tetris on Nandland Go Board

This repository implements a scaled-down **Nand2Tetris Hack Computer** targeting the **Nandland Go Board** (Lattice **iCE40 HX1K**, `vq100` package) alongside a full-stack build pipeline that compiles **Jack -> VM -> Hack Assembly -> `.hack` Binary -> FPGA Bitstream (`hack.bin`)**.

## Hardware Constraints & Architecture Rules
When modifying Verilog modules, Jack code, or OS files, strictly adhere to the iCE40 HX1K resource limits:
- **Total Block RAM (EBR):** 64 Kbits (8 KB across 16 × 4-Kbit blocks).
- **Program ROM (`Hack_ROM.v`):** 2,048 × 16-bit words (`11-bit` address `0x0000`–`0x07FF`, uses 8 EBR blocks). Compiled `.hack` binaries **must not exceed 2,048 lines**.
- **Data RAM (`Hack_Memory.v`):** 1,024 × 16-bit words (`10-bit` address `0x0000`–`0x03FF`, uses 4 EBR blocks).
  - Stack Pointer (`SP`) initializes at `256` (`0x0100`). Keep call depth and local variables within `256`–`1023`.
  - **Do not use `Memory.alloc()` or heap objects** unless a custom heap allocator starting below `1024` is added; the standard Nand2Tetris heap starts at `2048` (`0x0800`), which is out of bounds.
- **No Framebuffer:** The standard 8K screen memory (`0x4000`–`0x5FFF`) does not fit in Block RAM.

## Memory-Mapped I/O (`Hack_Memory.v`)
Standard Nand2Tetris I/O addresses are remapped to the Go Board's onboard peripherals:
- **`0x0000`–`0x03FF` (`0`–`1023`):** Data RAM (1K × 16-bit).
- **`0x4000` (`16384`, replaces `SCREEN`):** Write-only display register:
  - Bits `[7:0]`: Displayed as 2 hex digits on the two 7-segment displays (`Segment1` = upper nibble, `Segment2` = lower nibble).
  - Bits `[11:8]`: Displayed on `LED_1` through `LED_4`.
- **`0x6000` (`24576`, replaces `KBD`):** Read-only live button register:
  - Bits `[3:0]`: Logic level of `Switch_1` through `Switch_4` (reads `0` when released and `1` when pressed on the Go Board). Bits `[15:4]` read as `0`.
- **`0x6001` (`24577`, replaces `KBD` events):** Hardware-latched press register:
  - Bits `[3:0]`: Sticky `1` for each switch that has been pressed since the last acknowledgement (bit 0 = `Switch_1`). A quick tap is captured even if the CPU is busy elsewhere.
  - Write `1`s to clear the bits you handled (write-1-to-clear). `Switch_3`/`Switch_4` events are latched too, but the demo ignores them.
  - Buttons are debounced for ~10 ms by `Debounce_Switch.v`; a held switch produces exactly one event, so holding it does not auto-repeat.

## Software & OS Guidelines (`src/` and `os/`)
- **Source layout (`src/`):** `src/ScoreboardMain.jack` holds the demo source (class `Main`); `src/Main.jack` is a relative symlink to it. The build copies only `Main.jack` into `build/`, so the Jack class name continues to match the compiled filename and `Sys.init` can call `Main.main`.
- **Lightweight OS (`os/`):** Do not copy the full Nand2Tetris OS library into `os/`, as it exceeds the 2,048-instruction ROM limit.
  - `os/Sys.vm`: Minimal `Sys.init` that calls `Main.main` and loops on exit.
  - `os/Memory.vm`: Minimal `Memory.peek` and `Memory.poke` (~25 instructions).
  - If Jack code uses `*` or `/`, copy only `/opt/nand2tetris/tools/OS/Math.vm` into `os/`.
- **Clock Speed (`Hack_Top.v`):** `r_Div` divides the 25 MHz clock (`8-bit` counter, ~97.7 kHz CPU tick) so latched button events are serviced in under 50 ms. Increase the divider width to slow execution down for debugging, or reduce it (e.g., 1-bit toggle for 12.5 MHz) for full-speed execution, ensuring at least 1 clock cycle between Block RAM address setup and CPU latch (`i_Enable`).

## Build & Flash Workflow (macOS Docker Host)
1. **Build inside Devcontainer:** Run `make` in the container terminal to execute `JackCompiler.sh` -> `VMTranslator.sh` -> `Assembler.sh` -> `yosys` -> `nextpnr-ice40` -> `icepack`, producing `hack.bin`.
   - The stock Nand2Tetris tool suite ships no VM translator, so this repo provides one: `VMTranslator.sh` wraps `tools/VMTranslator.py` and implements the full VM instruction set (bootstrap, arithmetic, memory segments, branching, functions, and `call`/`return`). The build calls the bundled script, not one from `PATH`.
2. **Flash on macOS Host:** Docker Desktop on macOS does not support USB passthrough. Run `iceprog hack.bin` from a native macOS terminal in the mounted workspace folder, or run `make upload` (which waits for `hack.bin` to change, then flashes).
3. **macOS FTDI Driver Note:** If `iceprog` cannot claim the USB device, run `sudo kextunload -b com.apple.driver.AppleUSBFTDI` on the macOS host first.

## Changelog & Version Control
This repository is tracked with Git and follows [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/) together with [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
- Record every user-visible change in `CHANGELOG.md` under `## [Unreleased]` in the same commit as the change.
- Group entries under the standard categories, creating only those that apply: `Added`, `Changed`, `Deprecated`, `Removed`, `Fixed`, `Security`.
- Never edit the contents of an already released version section; correct mistakes with a new entry under `[Unreleased]`.
- On release, rename `## [Unreleased]` to `## [x.y.z] - YYYY-MM-DD` (ISO 8601 date) and add a fresh, empty `## [Unreleased]` section above it.
- Do not commit build artifacts (`build/`, `program.hack`, `hack.json`, `hack.asc`, `hack.bin`) or `.DS_Store`; they are covered by `.gitignore`.
