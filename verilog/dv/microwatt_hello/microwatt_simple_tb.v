`timescale 1ns/1ps

module microwatt_simple_tb;
    reg clk;
    reg rst;
    
    // Wishbone signals
    reg [31:0] wb_adr;
    reg [31:0] wb_dat_i;
    wire [31:0] wb_dat_o;
    reg [3:0] wb_sel;
    reg wb_cyc;
    reg wb_stb;
    reg wb_we;
    wire wb_ack;
    
    wire [7:0] status;
    
    // Clock generation - 10ns period (100MHz)
    always #5 clk = ~clk;
    
    // Monitor state changes with detailed output
    always @(posedge clk) begin
        if (dut.state != 0 || dut.ctrl_reg != 0)
            $display("[%t] State=%d PC=%d Result=%d Status=0x%02h Ctrl=0x%08h", 
                     $time, dut.state, dut.pc, dut.result_reg, status, dut.ctrl_reg);
    end
    
    // Instantiate Microwatt
    microwatt_tiny dut (
        .clk(clk),
        .rst(rst),
        .wb_adr_i(wb_adr),
        .wb_dat_i(wb_dat_i),
        .wb_dat_o(wb_dat_o),
        .wb_sel_i(wb_sel),
        .wb_cyc_i(wb_cyc),
        .wb_stb_i(wb_stb),
        .wb_we_i(wb_we),
        .wb_ack_o(wb_ack),
        .status_o(status)
    );
    
    // Wishbone write task
    task wb_write;
        input [31:0] addr;
        input [31:0] data;
        begin
            @(posedge clk);
            #1;  // Small delay
            wb_adr = addr;
            wb_dat_i = data;
            wb_sel = 4'hF;
            wb_cyc = 1;
            wb_stb = 1;
            wb_we = 1;
            
            // Wait for ack
            @(posedge clk);
            while (!wb_ack) @(posedge clk);
            
            @(posedge clk);
            #1;
            wb_cyc = 0;
            wb_stb = 0;
            wb_we = 0;
            wb_adr = 0;
            wb_dat_i = 0;
        end
    endtask
    
    // Wishbone read task
    task wb_read;
        input [31:0] addr;
        output [31:0] data;
        begin
            @(posedge clk);
            #1;
            wb_adr = addr;
            wb_sel = 4'hF;
            wb_cyc = 1;
            wb_stb = 1;
            wb_we = 0;
            
            @(posedge clk);
            while (!wb_ack) @(posedge clk);
            data = wb_dat_o;
            
            @(posedge clk);
            #1;
            wb_cyc = 0;
            wb_stb = 0;
            wb_adr = 0;
        end
    endtask
    
    integer i;
    reg [31:0] result;
    reg [31:0] ctrl_check, status_check;
    
    initial begin
        $dumpfile("microwatt_simple.vcd");
        $dumpvars(0, microwatt_simple_tb);
        
        // Initialize
        clk = 0;
        rst = 1;
        wb_adr = 0;
        wb_dat_i = 0;
        wb_sel = 0;
        wb_cyc = 0;
        wb_stb = 0;
        wb_we = 0;
        
        // Reset
        repeat(10) @(posedge clk);
        rst = 0;
        repeat(10) @(posedge clk);
        
        $display("\n========================================");
        $display("Starting Microwatt Standalone Test");
        $display("========================================\n");
        
        $display("1. Initial State Check");
        $display("   State=%d, Ctrl=0x%08h, Status=0x%08h", 
                 dut.state, dut.ctrl_reg, dut.status_reg);
        
        // Write test data to memory
        $display("\n2. Writing test data to memory...");
        for (i = 0; i < 8; i = i + 1) begin
            wb_write(i * 4, i + 1);
            $display("   Wrote %2d to address 0x%03h", i+1, i*4);
        end
        
        // Verify memory writes
        $display("\n3. Reading back memory to verify...");
        for (i = 0; i < 8; i = i + 1) begin
            wb_read(i * 4, result);
            if (result == i + 1)
                $display("   [OK] Address 0x%03h = %2d", i*4, result);
            else
                $display("   [FAIL] Address 0x%03h = %2d (expected %2d)", i*4, result, i+1);
        end
        
        // Start execution
        $display("\n4. Starting Microwatt (writing 0x1 to ctrl @ 0x400)...");
        wb_write(32'h400, 32'h00000001);
        
        // Check control register was written
        repeat(5) @(posedge clk);
        wb_read(32'h400, ctrl_check);
        $display("   Control register = 0x%08h", ctrl_check);
        $display("   Module state = %d", dut.state);
        $display("   Status = 0x%02h", status);
        
        // Give time for execution
        $display("\n5. Waiting for execution to complete...");
        repeat(200) @(posedge clk);
        
        // Check status
        wb_read(32'h404, status_check);
        $display("   Status register = 0x%08h", status_check);
        $display("   Module state = %d", dut.state);
        
        // Read result
        $display("\n6. Reading result from 0x408...");
        wb_read(32'h408, result);
        $display("   Result = %d (0x%08h)", result, result);
        
        // Check result
        $display("\n========================================");
        if (result == 36) begin
            $display("TEST PASSED! 1+2+3+4+5+6+7+8 = %d", result);
        end else begin
            $display("TEST FAILED! Expected 36, got %d", result);
        end
        $display("========================================\n");
        
        #1000;
        $finish;
    end
    
    // Safety timeout
    initial begin
        #200000;
        $display("\n[TIMEOUT] Test did not complete in time");
        $display("Final state: State=%d, Status=0x%02h, Result=%d", 
                 dut.state, status, dut.result_reg);
        $finish;
    end

endmodule
