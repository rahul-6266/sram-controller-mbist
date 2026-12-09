`timescale 1ns/1ps

module sram_mbist_top #(
    parameter integer ADDR_WIDTH = 4,
    parameter integer DATA_WIDTH = 8
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  sys_req,
    input  wire                  sys_we,
    input  wire [ADDR_WIDTH-1:0] sys_addr,
    input  wire [DATA_WIDTH-1:0] sys_wdata,
    output reg  [DATA_WIDTH-1:0] sys_rdata,
    input  wire                  bist_start,
    output reg                   bist_done,
    output reg                   bist_fail,
    output reg  [ADDR_WIDTH-1:0] fail_addr,
    input  wire                  fault_en,
    input  wire [1:0]            fault_type,
    input  wire [ADDR_WIDTH-1:0] fault_addr,
    input  wire [2:0]            fault_bit
);
    localparam integer DEPTH = 1 << ADDR_WIDTH;
    localparam [DATA_WIDTH-1:0] PAT_ZERO = {DATA_WIDTH{1'b0}};
    localparam [DATA_WIDTH-1:0] PAT_ONE  = {DATA_WIDTH{1'b1}};

    reg [DATA_WIDTH-1:0] sram_mem [0:DEPTH-1];

    localparam [3:0] S_IDLE  = 4'd0, S_M0_W0 = 4'd1, S_M1_R0 = 4'd2, S_M1_W1 = 4'd3,
                     S_M2_R1 = 4'd4, S_M2_W0 = 4'd5, S_M3_R0 = 4'd6, S_M3_W1 = 4'd7,
                     S_M4_R1 = 4'd8, S_M4_W0 = 4'd9, S_M5_R0 = 4'd10, S_DONE = 4'd11;

    reg [3:0]            state;
    reg [ADDR_WIDTH-1:0] b_addr;

    function automatic [DATA_WIDTH-1:0] apply_wr_fault;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] old_val, new_val;
        reg   [DATA_WIDTH-1:0] res;
        begin
            res = new_val;
            if (fault_en && (addr == fault_addr)) begin
                if (fault_type == 2'd0)      res[fault_bit] = 1'b0;
                else if (fault_type == 2'd1) res[fault_bit] = 1'b1;
                else if (fault_type == 2'd2 && !old_val[fault_bit] && new_val[fault_bit]) res[fault_bit] = 1'b0;
            end
            apply_wr_fault = res;
        end
    endfunction

    function automatic [DATA_WIDTH-1:0] apply_rd_fault;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] val;
        reg   [DATA_WIDTH-1:0] res;
        begin
            res = val;
            if (fault_en && (addr == fault_addr)) begin
                if (fault_type == 2'd0)      res[fault_bit] = 1'b0;
                else if (fault_type == 2'd1) res[fault_bit] = 1'b1;
            end
            apply_rd_fault = res;
        end
    endfunction

    integer idx;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE; b_addr <= 0; bist_done <= 0; bist_fail <= 0; fail_addr <= 0; sys_rdata <= 0;
            for (idx = 0; idx < DEPTH; idx = idx + 1) sram_mem[idx] <= PAT_ZERO;
        end else begin
            case (state)
                S_IDLE: begin
                    if (bist_start) begin
                        bist_done <= 0; bist_fail <= 0; fail_addr <= 0; b_addr <= 0; state <= S_M0_W0;
                    end else if (sys_req) begin
                        if (sys_we) sram_mem[sys_addr] <= apply_wr_fault(sys_addr, sram_mem[sys_addr], sys_wdata);
                        else        sys_rdata <= apply_rd_fault(sys_addr, sram_mem[sys_addr]);
                    end
                end
                S_M0_W0: begin
                    sram_mem[b_addr] <= apply_wr_fault(b_addr, sram_mem[b_addr], PAT_ZERO);
                    if (b_addr == {ADDR_WIDTH{1'b1}}) begin b_addr <= 0; state <= S_M1_R0; end
                    else b_addr <= b_addr + 1'b1;
                end
                S_M1_R0: begin
                    if (apply_rd_fault(b_addr, sram_mem[b_addr]) != PAT_ZERO) begin
                        bist_fail <= 1; fail_addr <= b_addr; state <= S_DONE;
                    end else state <= S_M1_W1;
                end
                S_M1_W1: begin
                    sram_mem[b_addr] <= apply_wr_fault(b_addr, sram_mem[b_addr], PAT_ONE);
                    if (b_addr == {ADDR_WIDTH{1'b1}}) begin b_addr <= 0; state <= S_M2_R1; end
                    else begin b_addr <= b_addr + 1'b1; state <= S_M1_R0; end
                end
                S_M2_R1: begin
                    if (apply_rd_fault(b_addr, sram_mem[b_addr]) != PAT_ONE) begin
                        bist_fail <= 1; fail_addr <= b_addr; state <= S_DONE;
                    end else state <= S_M2_W0;
                end
                S_M2_W0: begin
                    sram_mem[b_addr] <= apply_wr_fault(b_addr, sram_mem[b_addr], PAT_ZERO);
                    if (b_addr == {ADDR_WIDTH{1'b1}}) begin b_addr <= {ADDR_WIDTH{1'b1}}; state <= S_M3_R0; end
                    else begin b_addr <= b_addr + 1'b1; state <= S_M2_R1; end
                end
                S_M3_R0: begin
                    if (apply_rd_fault(b_addr, sram_mem[b_addr]) != PAT_ZERO) begin
                        bist_fail <= 1; fail_addr <= b_addr; state <= S_DONE;
                    end else state <= S_M3_W1;
                end
                S_M3_W1: begin
                    sram_mem[b_addr] <= apply_wr_fault(b_addr, sram_mem[b_addr], PAT_ONE);
                    if (b_addr == 0) begin b_addr <= {ADDR_WIDTH{1'b1}}; state <= S_M4_R1; end
                    else begin b_addr <= b_addr - 1'b1; state <= S_M3_R0; end
                end
                S_M4_R1: begin
                    if (apply_rd_fault(b_addr, sram_mem[b_addr]) != PAT_ONE) begin
                        bist_fail <= 1; fail_addr <= b_addr; state <= S_DONE;
                    end else state <= S_M4_W0;
                end
                S_M4_W0: begin
                    sram_mem[b_addr] <= apply_wr_fault(b_addr, sram_mem[b_addr], PAT_ZERO);
                    if (b_addr == 0) begin b_addr <= 0; state <= S_M5_R0; end
                    else begin b_addr <= b_addr - 1'b1; state <= S_M4_R1; end
                end
                S_M5_R0: begin
                    if (apply_rd_fault(b_addr, sram_mem[b_addr]) != PAT_ZERO) begin
                        bist_fail <= 1; fail_addr <= b_addr; state <= S_DONE;
                    end else if (b_addr == {ADDR_WIDTH{1'b1}}) state <= S_DONE;
                    else b_addr <= b_addr + 1'b1;
                end
                S_DONE: begin
                    bist_done <= 1;
                    if (!bist_start) state <= S_IDLE;
                end
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
