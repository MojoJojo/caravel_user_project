// Minimal Microwatt-like module for Caravel Hello World
`default_nettype none

module microwatt_tiny (
    input wire clk,
    input wire rst,
    
    // Wishbone slave interface
    input wire [31:0] wb_adr_i,
    input wire [31:0] wb_dat_i,
    output reg [31:0] wb_dat_o,
    input wire [3:0] wb_sel_i,
    input wire wb_cyc_i,
    input wire wb_stb_i,
    input wire wb_we_i,
    output reg wb_ack_o,
    
    // Simple status output
    output wire [7:0] status_o
);

    // Internal memory (256 words = 1KB)
    reg [31:0] memory [0:255];
    integer mem_init;
    initial begin
        for (mem_init = 0; mem_init < 256; mem_init = mem_init + 1)
            memory[mem_init] = 32'h0;
    end
    
    // Control and status registers
    reg [31:0] ctrl_reg;
    reg [31:0] status_reg;
    reg [31:0] result_reg;
    
    // Execution state
    localparam IDLE = 2'b00;
    localparam RUNNING = 2'b01;
    localparam DONE = 2'b10;
    
    reg [1:0] state;
    reg [7:0] pc;
    reg [7:0] exec_counter;
    
    // Wishbone interface - address decoding
    wire [9:0] word_addr = wb_adr_i[11:2];
    wire mem_access = (word_addr < 256);
    wire ctrl_access = (word_addr == 256);   // 0x400
    wire status_access = (word_addr == 257); // 0x404
    wire result_access = (word_addr == 258); // 0x408
    
    // Wishbone logic
    always @(posedge clk) begin
        if (rst) begin
            wb_ack_o <= 1'b0;
            wb_dat_o <= 32'h0;
        end else begin
            wb_ack_o <= 1'b0;
            
            if (wb_cyc_i && wb_stb_i && !wb_ack_o) begin
                wb_ack_o <= 1'b1;
                
                if (wb_we_i) begin
                    // Write
                    if (mem_access) begin
                        memory[word_addr[7:0]] <= wb_dat_i;
                    end else if (ctrl_access) begin
                        ctrl_reg <= wb_dat_i;
                    end
                end else begin
                    // Read
                    if (mem_access) begin
                        wb_dat_o <= memory[word_addr[7:0]];
                    end else if (ctrl_access) begin
                        wb_dat_o <= ctrl_reg;
                    end else if (status_access) begin
                        wb_dat_o <= status_reg;
                    end else if (result_access) begin
                        wb_dat_o <= result_reg;
                    end else begin
                        wb_dat_o <= 32'hDEADBEEF;
                    end
                end
            end
        end
    end
    
    // Execution logic (separate from Wishbone)
    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            pc <= 8'h0;
            exec_counter <= 8'h0;
            result_reg <= 32'h0;
            status_reg <= 32'h0;
            ctrl_reg <= 32'h0;
        end else begin
            case (state)
                IDLE: begin
                    status_reg <= 32'h00000000;
                    
                    // Check for start command
                    if (ctrl_reg[0]) begin
                        state <= RUNNING;
                        pc <= 8'h0;
                        result_reg <= 32'h0;
                        exec_counter <= 8'h0;
                    end
                    
                    // Check for reset command
                    if (ctrl_reg[1]) begin
                        ctrl_reg <= 32'h0;
                        result_reg <= 32'h0;
                    end
                end
                
                RUNNING: begin
                    status_reg <= 32'h00000001;
                    
                    // Add numbers from memory[0:7]
                    if (pc < 8) begin
                        // Wait one cycle between operations
                        if (exec_counter == 0) begin
                            result_reg <= result_reg + memory[pc];
                            exec_counter <= 1;
                        end else begin
                            pc <= pc + 1;
                            exec_counter <= 0;
                        end
                    end else begin
                        state <= DONE;
                        ctrl_reg <= {ctrl_reg[31:1], 1'b0};  // Clear start bit
                    end
                end
                
                DONE: begin
                    status_reg <= 32'h00000002;
                end
                
                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end
    
    assign status_o = status_reg[7:0];

endmodule

`default_nettype wire
