// SPDX-FileCopyrightText: 2020 Efabless Corporation
// Licensed under the Apache License, Version 2.0

#include <defs.h>
#include <stub.c>

// Helper function to print hex values
void print_hex(uint32_t val, int digits) {
    for (int i = (4*digits)-4; i >= 0; i -= 4) {
        int digit = (val >> i) & 0xF;
        if (digit < 10) {
            putchar('0' + digit);
        } else {
            putchar('a' + digit - 10);
        }
    }
}

// Memory map for Microwatt in user project
#define MICROWATT_BASE 0x30000000
#define MICROWATT_MEM(offset) (*(volatile uint32_t*)(MICROWATT_BASE + (offset)))

#define MICROWATT_CTRL   MICROWATT_MEM(0x400)  // Control register
#define MICROWATT_STATUS MICROWATT_MEM(0x404)  // Status register
#define MICROWATT_RESULT MICROWATT_MEM(0x408)  // Result register

// Control bits
#define CTRL_START (1 << 0)
#define CTRL_RESET (1 << 1)

// Status bits
#define STATUS_DONE (1 << 1)

void main()
{
    int i;
    
    /* 
     * Configure IO: GPIO mode for output on lower 8 bits
     * These will show Microwatt status
     */
    reg_mprj_io_8  = GPIO_MODE_USER_STD_OUTPUT;
    reg_mprj_io_9  = GPIO_MODE_USER_STD_OUTPUT;
    reg_mprj_io_10 = GPIO_MODE_USER_STD_OUTPUT;
    reg_mprj_io_11 = GPIO_MODE_USER_STD_OUTPUT;
    reg_mprj_io_12 = GPIO_MODE_USER_STD_OUTPUT;
    reg_mprj_io_13 = GPIO_MODE_USER_STD_OUTPUT;
    reg_mprj_io_14 = GPIO_MODE_USER_STD_OUTPUT;
    reg_mprj_io_15 = GPIO_MODE_USER_STD_OUTPUT;
    
    /* Apply configuration */
    reg_mprj_xfer = 1;
    while (reg_mprj_xfer == 1);

    // Enable UART
    reg_uart_enable = 1;
    
    print("\n");
    print("============================================\n");
    print("  Caravel + Microwatt Hello World Test\n");
    print("============================================\n\n");
    
    print("Hello from Management Core (RISC-V)!\n");
    
    // Step 1: Reset Microwatt
    print("Step 1: Resetting Microwatt...\n");
    MICROWATT_CTRL = CTRL_RESET;
    MICROWATT_CTRL = 0;
    
    // Step 2: Load test data into Microwatt memory
    print("Step 2: Loading test data...\n");
    // Load 8 numbers: 1, 2, 3, 4, 5, 6, 7, 8
    // Microwatt will add them: result should be 36 (0x24)
    for (i = 0; i < 8; i++) {
        MICROWATT_MEM(i * 4) = i + 1;
    }
    print("  Loaded: 1+2+3+4+5+6+7+8 (expecting 36)\n");
    
    // Step 3: Start Microwatt execution
    print("Step 3: Starting Microwatt...\n");
    MICROWATT_CTRL = CTRL_START;
    
    // Step 4: Wait for completion
    print("Step 4: Waiting for completion...\n");
    int timeout = 100000;
    while (timeout-- > 0) {
        uint32_t status = MICROWATT_STATUS;
        if (status & STATUS_DONE) {
            print("  Microwatt completed!\n");
            break;
        }
    }
    
    if (timeout <= 0) {
        print("ERROR: Timeout waiting for Microwatt\n");
        return;
    }
    
    // Step 5: Read result
    print("Step 5: Reading result...\n");
    uint32_t result = MICROWATT_RESULT;
    
    print("  Result: 0x");
    print_hex(result, 8);
    print("\n");
    
    if (result == 0x24) {
        print("\n");
        print("========================================\n");
        print("  SUCCESS! Hello from Microwatt!\n");
        print("========================================\n");
    } else {
        print("\n");
        print("FAIL: Expected 0x24, got 0x");
        print_hex(result, 8);
        print("\n");
    }
    
    print("\nTest complete.\n");
}
