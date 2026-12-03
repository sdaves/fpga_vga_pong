# Directories and Files
JACK_DIR    = src
OS_DIR      = os
BUILD_DIR   = build
VERILOG_SRC = Hack_Top.v Hack_CPU.v Hack_ALU.v Hack_ROM.v Hack_Memory.v Debounce_Switch.v Debounce_Buttons.v VGA_Sync.v Pong_Display.v Pong_Engine.v Binary_To_7Seg.v

all: hack.bin

# 1. Jack -> VM (Compiles src/*.jack and copies lightweight os/*.vm into build/)
$(BUILD_DIR)/Main.vm: $(wildcard $(JACK_DIR)/*.jack) $(wildcard $(OS_DIR)/*.vm)
	mkdir -p $(BUILD_DIR)
	cp $(JACK_DIR)/Main.jack $(BUILD_DIR)/
	cp $(OS_DIR)/*.vm $(BUILD_DIR)/
	JackCompiler.sh $(BUILD_DIR)

# 2. VM -> Assembly (Translates all .vm files in build/ with bootstrap code)
$(BUILD_DIR)/$(BUILD_DIR).asm: $(BUILD_DIR)/Main.vm
	./VMTranslator.sh $(BUILD_DIR)

# 3. Assembly -> Hack Binary (Assembles into program.hack)
program.hack: $(BUILD_DIR)/$(BUILD_DIR).asm
	Assembler.sh $(BUILD_DIR)/$(BUILD_DIR).asm
	cp $(BUILD_DIR)/$(BUILD_DIR).hack program.hack
	@echo "=========================================="
	@echo "ROM Usage: $$(wc -l < program.hack) / 3072 instructions"
	@echo "=========================================="
	@if [ $$(wc -l < program.hack) -gt 3072 ]; then \
		echo "ERROR: ROM overflow: $$(wc -l < program.hack) > 3072 instructions"; \
		exit 1; \
	fi

# 4. FPGA Synthesis & Bitstream Generation
hack.json: $(VERILOG_SRC) program.hack
	yosys -p "synth_ice40 -top Hack_Top -json hack.json" $(VERILOG_SRC)

hack.asc: hack.json Go_Board_Constraints.pcf
	nextpnr-ice40 --hx1k --package vq100 --freq 25 --json hack.json --pcf Go_Board_Constraints.pcf --asc hack.asc

hack.bin: hack.asc
	icepack hack.asc hack.bin

# 5. Flash the bitstream (waits for hack.bin to change, then programs the board)
upload:
	L=$$(stat -f %m hack.bin); while true; do N=$$(stat -f %m hack.bin); [ "$$L" != "$$N" ] && L=$$N && iceprog hack.bin; sleep 1; done
	
clean:
	rm -rf $(BUILD_DIR) program.hack hack.json hack.asc hack.bin

.PHONY: all upload clean
