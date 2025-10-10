CC_x64 := x86_64-w64-mingw32-gcc
CC_x86 := i686-w64-mingw32-gcc

# Build directory
BUILD_DIR := build/dist

# UDRL Compliant Compilation Flags
# Optimized for size and position-independent code
CFLAGS := -Os
CFLAGS += -masm=intel
CFLAGS += -fno-asynchronous-unwind-tables
CFLAGS += -fno-ident
CFLAGS += -fpack-struct=8
CFLAGS += -falign-functions=1
CFLAGS += -ffunction-sections
CFLAGS += -falign-jumps=1
CFLAGS += -falign-labels=1
CFLAGS += -fPIC
CFLAGS += -Wall
CFLAGS += -Wno-pointer-arith
CFLAGS += -w

# NOTE: BokuLoader only supports x64 architecture
# x86 is not supported due to RUNTIME_FUNCTION and stack spoofing requirements
bokuloader: clean bokuloader-x64

bokuloader-x64:
	@echo "[*] Building BokuLoader x64 (UDRL compliant)..."
	@mkdir -p $(BUILD_DIR)
	$(CC_x64) $(CFLAGS) -c src/BokuLoader.c -o $(BUILD_DIR)/BokuLoader.x64.o
	@echo "[+] Built: $(BUILD_DIR)/BokuLoader.x64.o"
	@objdump -t $(BUILD_DIR)/BokuLoader.x64.o | grep -i reflectiveloader || echo "[!] Warning: ReflectiveLoader symbol not found"

clean:
	@echo "[*] Cleaning build artifacts..."
	rm -f $(BUILD_DIR)/*.o
	rm -f ./*.c

test:
	@echo "[*] Testing UDRL compliance..."
	@echo "[*] Checking x64 object file..."
	@if [ -f $(BUILD_DIR)/BokuLoader.x64.o ]; then \
		objdump -t $(BUILD_DIR)/BokuLoader.x64.o | grep -i reflectiveloader && \
		echo "[+] ReflectiveLoader export found - UDRL compliant!" || \
		echo "[-] ReflectiveLoader export NOT found - NOT UDRL compliant!"; \
	else \
		echo "[-] $(BUILD_DIR)/BokuLoader.x64.o not found. Run 'make' first."; \
	fi
	@echo "[*] UDRL compliance check complete"

.PHONY: bokuloader bokuloader-x64 clean test
