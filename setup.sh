#!/bin/bash
set -e

echo "Setting up Caravel + Microwatt..."

# Initialize submodule
if [ ! -f "caravel/verilog/rtl/caravel.v" ]; then
    echo "Initializing Caravel submodule..."
    git submodule update --init --recursive
fi

# Check for iverilog
if ! command -v iverilog &> /dev/null; then
    echo "ERROR: iverilog not found. Install with:"
    echo "  sudo apt-get install iverilog gtkwave"
    exit 1
fi

echo "Setup complete!"
echo ""
echo "Run the test:"
echo "  cd verilog/dv/microwatt_hello"
echo "  make clean && make"
