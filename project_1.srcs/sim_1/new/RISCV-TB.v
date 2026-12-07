`timescale 1ns / 1ps

module RISCV_TB;

    reg clk;
    reg reset;
    reg sw_stall;
    reg [7:0] switches;

    wire [15:0] DataAddr;

    // Shorten the CPU enable interval so the ROM loop runs in simulation.
    RISCV_Top #(.CPU_TICK_CYCLES(6)) uut (
        .clk(clk),
        .reset(reset),
        .sw_stall(sw_stall),
        .switches(switches),
        .DataAddr(DataAddr)
    );

    // 100 MHz board clock.
    always #5 clk = ~clk;

    integer a, b;
    initial begin
        clk = 0;
        reset = 1;
        sw_stall = 0;
        switches = 0;
        repeat (2) @(negedge clk);
        reset = 0;
        // An MMIO store would alias RAM word 2 without address decoding.
        uut.dmem.RAM[2] = 32'hfeedbeef;
        for (a = 0; a < 16; a = a + 1) begin
            for (b = 0; b < 16; b = b + 1) begin
                switches = {b[3:0], a[3:0]};
                repeat (70) @(negedge clk);
                if (DataAddr !== a + b)
                    $fatal(1, "A=%d B=%d LEDs=%h", a, b, DataAddr);
            end
        end
        sw_stall = 1;
        switches = 0;
        repeat (70) @(negedge clk);
        if (DataAddr !== 16'd30) $fatal(1, "Result changed during pause");
        sw_stall = 0;
        repeat (70) @(negedge clk);
        if (DataAddr !== 0 || uut.dmem.RAM[2] !== 32'hfeedbeef)
            $fatal(1, "Resume or RAM isolation failed");
        $display("PASS: all 256 switch sums, pause/resume and RAM isolation");
        $finish;
    end
endmodule
