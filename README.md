# Nand2Tetris on the Nandland Go Board

A complete **Jack → VM → Hack assembly → `.hack` → FPGA bitstream** toolchain targeting the
[Nandland Go Board](https://nandland.com/the-go-board/) (Lattice **iCE40 HX1K**, `vq100`).

The current program is a two-player **Pong** game: the Hack CPU runs the game controller, while
VGA timing, sprites, ball physics, scoring, and button debouncing are implemented in Verilog.

## Hardware

| Resource | Amount |
| --- | --- |
| FPGA | Lattice iCE40 HX1K, `vq100` |
| Clock | 25 MHz board oscillator |
| Program ROM | 3,072 × 16-bit (12 EBR blocks) |
| Data RAM | 1,024 × 16-bit (4 EBR blocks) |
| Video | 640 × 480 @ ~59.5 Hz VGA, 3-3-3 RGB |
| I/O | 4 push buttons, 4 LEDs, dual 7-segment display |

All 16 EBR blocks are used. There is **no framebuffer**; a static 4-pixel border, the paddles, and the
ball are drawn by comparing the live VGA pixel counters against a few position registers. The
permanent border gives capture/scaling devices a constant bounding box instead of forcing them to
guess the game extents from the moving sprites.

## Controls

| Input | Action |
| --- | --- |
| `Switch_1` / `Switch_2` | Left paddle up / down |
| `Switch_3` / `Switch_4` | Right paddle up / down |

The 7-segment display shows the score as `P1P2`. The first player to **9** wins, the display
freezes at `90` or `09`, and releasing all buttons followed by a fresh press starts a new match.

Each paddle contact speeds the ball up by roughly **10%**, compounding per hit up to a cap of
8 px/frame horizontally and 6 px/frame vertically. A goal resets the ball and the speed ramp to
the base serve speed.

## Build

You need the Nand2Tetris tool suite (`JackCompiler.sh`, `Assembler.sh`), plus
`yosys`, `nextpnr-ice40`, and `icepack`.

```sh
make            # Jack -> VM -> asm -> program.hack -> hack.bin
```

The build fails if `program.hack` exceeds the 3,072-instruction ROM limit.

### Flashing

On the macOS host (Docker Desktop does not pass USB devices through):

```sh
iceprog hack.bin
```

Or use the upload helper, which waits for `hack.bin` to change and then flashes it:

```sh
make upload
```

If `iceprog` cannot claim the board, unload the Apple FTDI driver first:

```sh
sudo kextunload -b com.apple.driver.AppleUSBFTDI
```

## Memory-Mapped I/O

| Address | Access | Purpose |
| --- | --- | --- |
| `0x0000`–`0x03FF` | R/W | Data RAM (1K words) |
| `0x4000` | W | 7-segment score in bits `[7:0]`, LEDs in bits `[11:8]` |
| `0x4001` / `0x4002` | W | Left / right paddle Y position |
| `0x4005` | W | Reset the Pong engine |
| `0x6000` | R | Debounced button levels (`Switch_1` = bit 0) |
| `0x6001` | R/W | Latched press events; write `1`s to clear |
| `0x6002` | R | VGA frame counter |
| `0x6003` | R | Packed Pong score (P1 high nibble, P2 low nibble) |
| `0x6004` | R | Pong game-over flag (bit 0) |

## Project Layout

| Path | Contents |
| --- | --- |
| `src/PongMain.jack` | Active Pong controller (class `Main`) |
| `src/ScoreboardMain.jack` | Earlier counter/button demo (also class `Main`) |
| `src/Main.jack` | Symlink selecting which demo is built |
| `os/` | Minimal `Sys.init` and `Memory.peek`/`poke` |
| `tools/VMTranslator.py` | VM translator used by `VMTranslator.sh` |
| `Hack_Top.v` | Top level and CPU clock divider |
| `Hack_CPU.v`, `Hack_ALU.v`, `Hack_ROM.v`, `Hack_Memory.v` | Hack computer |
| `Debounce_Buttons.v` | Shared ~8 ms button debounce |
| `VGA_Sync.v`, `Pong_Display.v`, `Pong_Engine.v` | Video and game hardware |
| `Go_Board_Constraints.pcf` | Pin assignments |

To build the counter demo instead, repoint the symlink:

```sh
ln -sf ScoreboardMain.jack src/Main.jack
```

See [`CHANGELOG.md`](CHANGELOG.md) for release history and [`AGENTS.md`](AGENTS.md) for
detailed hardware and software constraints.
