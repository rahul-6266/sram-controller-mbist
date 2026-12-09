`timescale 1ns/1ps

module sram_mbist_tb;
    localparam integer ADDR_WIDTH = 4, DATA_WIDTH = 8;
    reg clk = 0, rst_n = 0, sys_req = 0, sys_we = 0, bist_start = 0, fault_en = 0;
    reg [3:0] sys_addr = 0, fault_addr = 0;
    reg [7:0] sys_wdata = 0;
    reg [1:0] fault_type = 0;
    reg [2:0] fault_bit = 0;
    wire [7:0] sys_rdata;
    wire bist_done, bist_fail;
    wire [3:0] fail_addr;

    always #5 clk = ~clk;
    initial begin #200000; $display("FAIL [TIMEOUT]"); $fatal(1); end

    sram_mbist_top #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) dut (
        .clk(clk), .rst_n(rst_n), .sys_req(sys_req), .sys_we(sys_we),
        .sys_addr(sys_addr), .sys_wdata(sys_wdata), .sys_rdata(sys_rdata),
        .bist_start(bist_start), .bist_done(bist_done), .bist_fail(bist_fail),
        .fail_addr(fail_addr), .fault_en(fault_en), .fault_type(fault_type),
        .fault_addr(fault_addr), .fault_bit(fault_bit)
    );

    task run_bist(input exp_fail, input [3:0] exp_addr);
        begin
            @(negedge clk); bist_start = 1; @(posedge clk); @(negedge clk); bist_start = 0;
            while (!bist_done) @(posedge clk);
            if (bist_fail !== exp_fail) $fatal(1);
            if (exp_fail && (fail_addr !== exp_addr)) $fatal(1);
            @(posedge clk);
        end
    endtask

    initial begin
        $dumpfile("sram_mbist_tb.vcd"); $dumpvars(0, sram_mbist_tb);
        rst_n = 0; repeat (3) @(posedge clk); @(negedge clk); rst_n = 1;

        @(negedge clk); sys_req = 1; sys_we = 1; sys_addr = 4'd5; sys_wdata = 8'hA5;
        @(posedge clk); @(negedge clk); sys_we = 0;
        @(posedge clk); #1; if (sys_rdata !== 8'hA5) $fatal(1);
        @(negedge clk); sys_req = 0;

        fault_en = 0; run_bist(0, 4'd0);
        fault_en = 1; fault_type = 2'd0; fault_addr = 4'd7;  fault_bit = 3'd3; run_bist(1, 4'd7);
        fault_en = 1; fault_type = 2'd1; fault_addr = 4'd11; fault_bit = 3'd5; run_bist(1, 4'd11);
        fault_en = 1; fault_type = 2'd2; fault_addr = 4'd4;  fault_bit = 3'd2; run_bist(1, 4'd4);

        $display("ALL SRAM + MARCH C- MBIST TESTS PASSED");
        $finish;
    end
endmodule
