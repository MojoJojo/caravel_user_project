# Caravel + Microwatt Toy Processor

A proof-of-concept integration of a POWER-like processor module into the Caravel SoC framework.

**Note:** This uses a simplified toy module (not real Microwatt) that demonstrates the integration pattern.

## What It Does

- Simple processor module with Wishbone interface
- Adds 8 numbers from memory (1+2+3+4+5+6+7+8 = 36)
- Memory-mapped control/status registers
- Standalone testbench included

## Architecture
```
Testbench (Wishbone master)
    ↓
Microwatt Tiny Module
    - 1KB internal memory
    - Control/status registers
    - Simple state machine
```

## Prerequisites
```bash
# Install tools
sudo apt-get install iverilog gtkwave

# Install RISC-V toolchain (for full Caravel tests)
wget https://github.com/sifive/freedom-tools/releases/download/v2020.12.0/riscv64-unknown-elf-toolchain-10.2.0-2020.12.8-x86_64-linux-ubuntu14.tar.gz
tar -xzf riscv64-unknown-elf-toolchain-10.2.0-2020.12.8-x86_64-linux-ubuntu14.tar.gz
export PATH=$PWD/riscv64-unknown-elf-toolchain-10.2.0-2020.12.8-x86_64-linux-ubuntu14/bin:$PATH
```

## Quick Start
```bash
# Clone with Caravel submodule
git clone --recursive <your-repo>
cd caravel_user_project

# If you already cloned, initialize submodule:
git submodule update --init --recursive

# Run standalone test
cd verilog/dv/microwatt_hello
make clean
iverilog -o microwatt_simple.vvp \
    -I ../../rtl \
    ../../rtl/microwatt/microwatt_tiny.v \
    microwatt_simple_tb.v
vvp microwatt_simple.vvp

# View waveforms
gtkwave microwatt_simple.vcd
```

## Expected Output
```
========================================
Starting Microwatt Standalone Test
========================================

1. Initial State Check
2. Writing test data to memory...
3. Reading back memory to verify...
4. Starting Microwatt execution...
5. Waiting for execution to complete...
6. Reading result from 0x408...

========================================
TEST PASSED! 1+2+3+4+5+6+7+8 = 36
========================================
```

## Module Interface

### Wishbone Slave
- Address space: 0x000-0x3FF (memory), 0x400+ (registers)
- 0x000-0x3FC: 256-word memory
- 0x400: Control register (bit 0=start, bit 1=reset)
- 0x404: Status register (0=idle, 1=running, 2=done)
- 0x408: Result register

### Memory Map (from Caravel)
- Base: 0x30000000
- Control: 0x30000400
- Status: 0x30000404
- Result: 0x30000408

## Project Structure
```
verilog/
├── rtl/
│   ├── user_project_wrapper.v     # Caravel integration wrapper
│   └── microwatt/
│       └── microwatt_tiny.v       # Toy processor module
└── dv/
    └── microwatt_hello/
        ├── microwatt_simple_tb.v  # Standalone testbench
        ├── microwatt_hello.c      # Management firmware (unused in standalone)
        └── Makefile
```

## What This Is NOT

- ❌ Not a real POWER processor
- ❌ Not real Microwatt
- ❌ Doesn't execute POWER instructions
- ✅ Demonstrates Caravel integration pattern
- ✅ Shows Wishbone protocol usage
- ✅ Proves heterogeneous computing concept

## Next Steps

To use real Microwatt, you would need:
1. Full Microwatt VHDL source (15K+ lines)
2. VHDL-to-Verilog conversion
3. Dual Wishbone master interface
4. External instruction/data memories
5. Much larger area budget

## License

Apache 2.0 (following Caravel)

## Author

[Your Name]
