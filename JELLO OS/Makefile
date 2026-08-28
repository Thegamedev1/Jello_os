ASM=nasm

SRC_DIR=src
BUILD_DIR=build

.PHONY: all floppy_image kernel bootloader clean always

all: floppy_image

#
# Floppy image compilation layout
#
floppy_image: $(BUILD_DIR)/main_floppy.img

$(BUILD_DIR)/main_floppy.img: bootloader kernel
	# 1. Create a 1.44MB empty image filled with zeroes
	dd if=/dev/zero of=$(BUILD_DIR)/main_floppy.img bs=512 count=2880
	
	# 2. Format the image explicitly as FAT12
	mkfs.fat -F 12 -n "JELLO OS" $(BUILD_DIR)/main_floppy.img
	
	# 3. Write custom bootloader to sector 0 without overwriting FAT12 headers
	dd if=$(BUILD_DIR)/bootloader.bin of=$(BUILD_DIR)/main_floppy.img bs=512 count=1 conv=notrunc
	
	# 4. Inject KERNEL.BIN directly into the cluster grid layout
	mcopy -i $(BUILD_DIR)/main_floppy.img $(BUILD_DIR)/kernel.bin "::KERNEL.BIN"

#
# Bootloader Target
#
bootloader: $(BUILD_DIR)/bootloader.bin

$(BUILD_DIR)/bootloader.bin: always
	$(ASM) $(SRC_DIR)/bootloader/boot.asm -f bin -o $(BUILD_DIR)/bootloader.bin

#
# Kernel Target (Pure Flat Binary Assembly)
#
kernel: $(BUILD_DIR)/kernel.bin

$(BUILD_DIR)/kernel.bin: always
	$(ASM) $(SRC_DIR)/kernel/kernel.asm -f bin -I $(SRC_DIR)/kernel/ -o $(BUILD_DIR)/kernel.bin

#
# Helper directory constraints
#
always:
	mkdir -p $(BUILD_DIR)

#
# Clean Workspace
#
clean:
	rm -rf $(BUILD_DIR)/*