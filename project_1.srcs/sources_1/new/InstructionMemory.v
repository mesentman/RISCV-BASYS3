`timescale 1ns / 1ps
// Demo ROM: clear x1, set x2 to 1, and increment x1 in a loop.

module InstructionMemory(
    input [31:0] Address, // Byte address from the cache
    output [31:0] Instruction
    );

    reg [31:0] memory [63:0];

    initial begin
        // The loop starts at byte address 8.
        memory[0] = 32'h00000093; // addi x1, x0, 0
        memory[1] = 32'h00100113; // addi x2, x0, 1
        memory[2] = 32'h002080B3; // add x1, x1, x2
        memory[3] = 32'hffdff06f; // jal x0, -4
    end

    assign Instruction = memory[Address[31:2]];

endmodule
