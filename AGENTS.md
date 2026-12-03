# AGENTS.md — Nand2Tetris on Nandland Go Board

This repository implements a scaled-down **Nand2Tetris Hack Computer** targeting the **Nandland Go Board** (Lattice **iCE40 HX1K**, `vq100` package) alongside a full-stack build pipeline that compiles **Jack -> VM -> Hack Assembly -> `.hack` Binary -> FPGA Bitstream (`hack.bin`)**.

## Hardware Constraints & Architecture Rules
When modifying Verilog modules, Jack code, or OS files, strictly adhere to the iCE40 HX1K resource limits:
- **Total Block RAM (EBR):** 64 Kbits (8 KB across 16 × 4-Kbit blocks). All 16 blocks are now used: 12 for program ROM and 4 for data RAM.
- **Program ROM (`Hack_ROM.v`):** 3,072 × 16-bit words (`12-bit` address `0x0000`–`0x0BFF`, uses 12 EBR blocks). Compiled `.hack` binaries **must not exceed 3,072 lines**.
- **Data RAM (`Hack_Memory.v`):** 1,024 × 16-bit words (`10-bit` address `0x0000`–`0x03FF`, uses 4 EBR blocks).
  - Stack Pointer (`SP`) initializes at `256` (`0x0100`). Keep call depth and local variables within `256`–`1023`.
  - **Do not use `Memory.alloc()` or heap objects** unless a custom heap allocator starting below `1024` is added; the standard Nand2Tetris heap starts at `2048` (`0x0800`), which is out of bounds.
- **No Framebuffer:** The standard 8K screen memory (`0x4000`–`0x5FFF`) does not fit in Block RAM. VGA graphics are generated with a sprite renderer (`Pong_Display.v`) that compares the live pixel counters against a handful of position registers; no pixel buffer is stored. A permanent 4-pixel white border frames the active area so capture/scaling devices see a constant bounding box instead of guessing the game size from moving sprites.

## Memory-Mapped I/O (`Hack_Memory.v`)
Standard Nand2Tetris I/O addresses are remapped to the Go Board's onboard peripherals:
- **`0x0000`–`0x03FF` (`0`–`1023`):** Data RAM (1K × 16-bit).
- **`0x4000` (`16384`, replaces `SCREEN`):** Write-only display register:
  - Bits `[7:0]`: Displayed as 2 hex digits on the two 7-segment displays (`Segment1` = upper nibble, `Segment2` = lower nibble).
  - Bits `[11:8]`: Displayed on `LED_1` through `LED_4`.
- **`0x4001` (`16385`):** Write-only left paddle Y position (`0`–`400`, `80`-pixel paddle).
- **`0x4002` (`16386`):** Write-only right paddle Y position (`0`–`400`).
- **`0x4005` (`16389`):** Write `1` to reset the Pong engine (scores, ball, and game-over flag).
- **`0x6000` (`24576`, replaces `KBD`):** Read-only debounced button register:
  - Bits `[3:0]`: Debounced level of `Switch_1` through `Switch_4` (reads `0` when released and `1` when pressed on the Go Board). Bits `[15:4]` read as `0`.
- **`0x6001` (`24577`, replaces `KBD` events):** Hardware-latched press register:
  - Bits `[3:0]`: Sticky `1` for each switch that has been pressed since the last acknowledgement (bit 0 = `Switch_1`). A quick tap is captured even if the CPU is busy elsewhere.
  - Write `1`s to clear the bits you handled (write-1-to-clear).
  - Buttons are debounced for ~8 ms by `Debounce_Buttons.v`; a held switch produces exactly one event, so holding it does not auto-repeat.
- **`0x6002` (`24578`):** Read-only 8-bit VGA frame counter. It increments once per frame, so software can pace itself at ~60 Hz.
- **`0x6003` (`24579`):** Read-only packed Pong score: P1 in the high nibble, P2 in the low nibble. On a win the losing digit is forced to `0`, giving `0x90` or `0x09`.
- **`0x6004` (`24580`):** Read-only Pong game-over flag (bit 0). It stays set until `0x4005` resets the engine.

## VGA Output
The Go Board VGA port is driven directly from `Hack_Top.v` with a **640 × 480 @ ~59.5 Hz** mode from the 25 MHz board clock, using 3 bits per RGB channel:
- `VGA_Sync.v` generates the horizontal/vertical sync, active-pixel window, pixel coordinates, and a one-cycle frame tick.
- `Pong_Display.v` draws the left paddle, right paddle, and ball as white sprites on a black field. Positions are latched on the frame tick so CPU writes cannot tear a sprite mid-frame. A static 4-pixel white border is always drawn at the edges of the 640 × 480 active area.
- `Pong_Engine.v` runs the ball physics, wall/paddle collisions, scoring, and first-to-9 game-over logic in hardware; Jack only reads input, writes paddle positions, and mirrors the score to the 7-segment display.
- Pin assignments (added to `Go_Board_Constraints.pcf`): `HSync` 26, `VSync` 27, `R0` 36, `R1` 37, `R2` 40, `G0` 29, `G1` 30, `G2` 33, `B0` 28, `B1` 41, `B2` 42.

## Software & OS Guidelines (`src/` and `os/`)
- **Source layout (`src/`):** `src/PongMain.jack` is the active Pong game (class `Main`); `src/Main.jack` is a relative symlink to it. `src/ScoreboardMain.jack` preserves the earlier counter/button demo (also class `Main`); point the symlink at it to build that demo instead. The build copies only `Main.jack` into `build/`, so the Jack class name continues to match the compiled filename and `Sys.init` can call `Main.main`.
- **Pong controls:** `Switch_1`/`Switch_2` move the left paddle up/down; `Switch_3`/`Switch_4` move the right paddle. The score shows P1 in the left 7-segment digit and P2 in the right digit; the first player to 9 wins, the display freezes at `90` or `09`, and after releasing all buttons a fresh press starts a new match. Each paddle contact speeds the ball up by roughly 10% (compounding to a cap of 8/6 px per frame); a goal resets the ramp to the base serve speed.
- **Lightweight OS (`os/`):** Do not copy the full Nand2Tetris OS library into `os/`, as it exceeds the 3,072-instruction ROM limit.
  - `os/Sys.vm`: Minimal `Sys.init` that calls `Main.main` and loops on exit.
  - `os/Memory.vm`: Minimal `Memory.peek` and `Memory.poke` (~25 instructions).
  - If Jack code uses `*` or `/`, copy only `/opt/nand2tetris/tools/OS/Math.vm` into `os/`.
- **Clock Speed (`Hack_Top.v`):** `r_Div` is a 2-bit counter, giving a ~6.25 MHz CPU tick (25 MHz / 4). This keeps the ~2,500-instruction Pong controller comfortably ahead of the 60 Hz frame loop while still allowing four 25 MHz clocks between CPU enables for the synchronous ROM/RAM. Increase the divider width to slow execution for debugging, or reduce it for full speed, always keeping at least one clock cycle between Block RAM address setup and the CPU latch (`i_Enable`). A 1-bit divider (~12.5 MHz) also meets the current timing budget (~50 MHz maximum reported by nextpnr).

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
