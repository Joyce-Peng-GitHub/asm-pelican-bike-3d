# =============================================================================
# PELICAN PEDAL EXPRESS 3D - Pure Intel-Style x86-64 NASM Assembly Makefile
# =============================================================================

NASM      := nasm
NASMFLAGS := -f elf64 -Iinclude -g -F dwarf
CC        := gcc
LDFLAGS   := -lX11 -lGL -lm

TARGET    := pelican_bike
BUILD_DIR := build

SRCS := \
	src/main.asm \
	src/math3d.asm \
	src/primitives.asm \
	src/pelican_bike.asm \
	src/world.asm \
	src/gameplay.asm \
	src/hud.asm

OBJS := $(patsubst src/%.asm,$(BUILD_DIR)/%.o,$(SRCS))

.PHONY: all run demo clean

all: $(TARGET)

$(BUILD_DIR)/%.o: src/%.asm include/constants.inc include/state.inc | $(BUILD_DIR)
	$(NASM) $(NASMFLAGS) $< -o $@

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(TARGET): $(OBJS)
	$(CC) $(OBJS) -o $(TARGET) $(LDFLAGS)

run: $(TARGET)
	./$(TARGET)

demo: $(TARGET)
	./$(TARGET) --demo

clean:
	rm -rf $(BUILD_DIR) $(TARGET)
