`timescale 1ns / 1ps
// Read both switch banks and display their sum.

module InstructionMemory(
    input [31:0] Address, // Byte address from the cache
    output [31:0] Instruction
    );

    reg [31:0] memory [63:0];

    initial begin
        memory[0] = 32'h10002083; // lw  x1, 0x100(x0)
        memory[1] = 32'h10402103; // lw  x2, 0x104(x0)
        memory[2] = 32'h002081b3; // add x3, x1, x2
        memory[3] = 32'h10302423; // sw  x3, 0x108(x0)
        memory[4] = 32'hff1ff06f; // jal x0, -16
    end

    assign Instruction = memory[Address[31:2]];

endmodule
