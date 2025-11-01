#!/bin/bash
cat > Makefile << 'EOF'
# SPDX-FileCopyrightText: 2020 Efabless Corporation
# Licensed under the Apache License, Version 2.0

CARAVEL_ROOT ?= $(shell pwd)/../../..
DESIGNS ?= $(CARAVEL_ROOT)/..

# Compiler
CROSS_COMPILE = riscv32-unknown-elf-
CC = $(CROSS_COMPILE)gcc
OBJCOPY = $(CROSS_COMPILE)objcopy

# Paths
FIRMWARE_PATH = $(CARAVEL_ROOT)/verilog/dv/caravel
VERILOG_PATH = $(CARAVEL_ROOT)/verilog
RTL_PATH = $(VERILOG_PATH)/rtl
BEHAVIOURAL_MODELS = $(VERILOG_PATH)/dv/caravel

# Flags
CFLAGS = -march=rv32imc -mabi=ilp32 -Wl,-Bstatic,-T,$(FIRMWARE_PATH)/sections.lds,--strip-debug
CFLAGS += -ffreestanding -nostdlib -I $(FIRMWARE_PATH)

# Simulation
SIM = iverilog
SIMFLAGS = -DFUNCTIONAL -DSIM -I $(BEHAVIOURAL_MODELS) -I $(RTL_PATH)
SIMFLAGS += -I $(VERILOG_PATH)

.SUFFIXES:

all: microwatt_hello.vcd

%.elf: %.c $(FIRMWARE_PATH)/sections.lds $(FIRMWARE_PATH)/start.s
	$(CC) $(CFLAGS) -o $@ $(FIRMWARE_PATH)/start.s $

%.hex: %.elf
	$(OBJCOPY) -O verilog $< $@
	sed -i 's/@00000000/@00000000/' $@

%.vvp: %_tb.v %.hex
	$(SIM) $(SIMFLAGS) -o $@ $

%.vcd: %.vvp
	vvp $

clean:
	rm -f *.elf *.hex *.vvp *.vcd *.log

.PHONY: all clean
EOF

# Convert spaces to tabs in recipe lines (lines starting with whitespace after rules)
perl -i -pe 's/^        /\t/ if /^\s+\$/' Makefile

echo "Makefile created successfully!"
