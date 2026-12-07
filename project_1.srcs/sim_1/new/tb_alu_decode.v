`timescale 1ns / 1ps

module tb_alu_decode;
    reg [6:0] opcode;
    reg [2:0] funct3;
    reg bit30;
    reg [31:0] a, b;
    wire [3:0] control;
    wire [31:0] result;

    ALUDecoder decoder (.ALUOp(2'b10), .Opcode(opcode), .Funct3(funct3),
                        .Funct7(bit30), .ALUControl(control));
    ALU alu (.A(a), .B(b), .ALUControl(control), .Result(result), .Zero());

    task check;
        input [2:0] operation;
        input modifier;
        input [31:0] expected;
        begin
            funct3 = operation;
            bit30 = modifier;
            #1;
            if (result !== expected)
                $fatal(1, "opcode=%h funct3=%h bit30=%b got=%h expected=%h",
                       opcode, funct3, bit30, result, expected);
        end
    endtask

    integer form;
    initial begin
        a = 32'h80000001;
        for (form = 0; form < 2; form = form + 1) begin
            opcode = form == 0 ? 7'b0110011 : 7'b0010011;
            b = form == 0 ? 32'd33 : 32'd1;
            check(3'b001, 0, 32'h00000002);
            check(3'b101, 0, 32'h40000000);
            check(3'b101, 1, 32'hc0000000);
            b = 32'd1;
            check(3'b010, 0, 1);
            check(3'b011, 0, 0);
            check(3'b100, 0, 32'h80000000);
        end
        $display("PASS: register and immediate ALU decode");
        $finish;
    end
endmodule
