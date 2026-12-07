`timescale 1ns / 1ps

module RISCV_TB;

    reg clk;
    reg reset;
    reg sw_stall;

    wire [15:0] DataAddr;

    // Shorten the CPU enable interval so the ROM loop runs in simulation.
    RISCV_Top #(.CPU_TICK_CYCLES(6)) uut (
        .clk(clk),
        .reset(reset),
        .sw_stall(sw_stall),
        .DataAddr(DataAddr)
    );

    // 100 MHz board clock.
    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        sw_stall = 0;

        // Hold reset for two clock periods.
        #20;
        reset = 0;

        // Let the core execute several trips around the loop.
        #2000;

        if ((uut.reg_file.registers[1] >= 2) !== 1'b1 ||
            uut.reg_file.registers[2] !== 32'd1 ||
            (uut.PC_Out !== 32'd8 && uut.PC_Out !== 32'd12))
            $fatal(1, "Counter loop failed: x1=%h x2=%h PC=%h",
                   uut.reg_file.registers[1],
                   uut.reg_file.registers[2], uut.PC_Out);
        $display("PASS: counter loop, x1=%d", uut.reg_file.registers[1]);

        $finish;
    end

endmodule
