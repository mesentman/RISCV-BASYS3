`timescale 1ns / 1ps

module tb_L1Cache #(parameter ENTRIES = 256) ();

    reg clk;
    reg reset;
    reg [31:0] cpu_addr;
    reg [31:0] mem_instr;
    reg mem_ready;

    wire [31:0] cpu_instr;
    wire stall_cpu;
    wire [31:0] mem_addr;

    L1Cache #(.ENTRIES(ENTRIES)) uut (
        .clk(clk),
        .reset(reset),
        .cpu_addr(cpu_addr),
        .cpu_instr(cpu_instr),
        .stall_cpu(stall_cpu),
        .mem_addr(mem_addr),
        .mem_instr(mem_instr),
        .mem_ready(mem_ready)
    );

    always #5 clk = ~clk;

    initial begin
        #500;
        $fatal(1, "Cache test timed out");
    end

    initial begin
        clk = 0;
        reset = 1;
        cpu_addr = 32'h00000000;
        mem_instr = 32'h00000000;
        mem_ready = 1; // Assert ready for the initial fills.

        #20;
        reset = 0;
        #10;

        $display("--- TEST 1: First Request (Compulsory Miss) ---");
        cpu_addr = 32'h00000000;
        mem_instr = 32'hAAAA1111;

        wait (stall_cpu === 1'b0);
        #1;
        if (cpu_instr !== 32'hAAAA1111 || mem_addr !== 0)
            $fatal(1, "First fill failed: instr=%h addr=%h", cpu_instr, mem_addr);
        #9;

        $display("--- TEST 2: Second Request (Another Miss) ---");
        cpu_addr = 32'h00000004;
        mem_instr = 32'hBBBB2222;
        #1;
        if (stall_cpu !== 1) $fatal(1, "Address 4 should miss");
        wait (stall_cpu === 1'b0);
        #1;
        if (cpu_instr !== 32'hBBBB2222 || mem_addr !== 4)
            $fatal(1, "Second fill failed: instr=%h addr=%h", cpu_instr, mem_addr);
        #9;

        $display("--- TEST 3: Loop Back to Address 0 (HIT!) ---");
        cpu_addr = 32'h00000000;
        #1;
        if (stall_cpu !== 0 || cpu_instr !== 32'hAAAA1111)
            $fatal(1, "Address 0 hit failed");
        #9;

        $display("--- TEST 4: Loop Back to Address 4 (HIT!) ---");
        cpu_addr = 32'h00000004;
        #1;
        if (stall_cpu !== 0 || cpu_instr !== 32'hBBBB2222)
            $fatal(1, "Address 4 hit failed");
        #9;

        $display("--- TEST 5: Delayed Memory Test ---");
        mem_ready = 0;
        cpu_addr = 32'h00000008; // New address (Miss)
        mem_instr = 32'hCCCC3333;

        // Hold the response for three cycles.
        #30;
        if (stall_cpu !== 1 || mem_addr !== 8)
            $fatal(1, "Delayed memory did not hold the request");
        mem_ready = 1;
        wait (stall_cpu === 1'b0);
        #1;
        if (cpu_instr !== 32'hCCCC3333)
            $fatal(1, "Delayed fill returned %h", cpu_instr);

        // The first word beyond the cache capacity conflicts with address 0 in this direct-mapped cache.
        #9;
        cpu_addr = 4 * ENTRIES;
        mem_instr = 32'hDDDD4444;
        #1;
        if (stall_cpu !== 1) $fatal(1, "Conflicting address should miss");
        wait (stall_cpu === 1'b0);
        #1;
        if (cpu_instr !== 32'hDDDD4444)
            $fatal(1, "Conflicting-line refill failed");
        cpu_addr = 0;
        #1;
        if (stall_cpu !== 1)
            $fatal(1, "Old line should miss after replacement");

        $display("PASS: misses, hits, delayed response, and tag replacement");
        $finish;
    end

endmodule
