`timescale 1ns / 1ps

module RISCV_Top #(
    parameter integer CPU_TICK_CYCLES = 16_777_216
)(
    input clk,
    input reset,
    output [15:0] DataAddr,
    input wire sw_stall,
    input wire [7:0] switches
    );

    wire enable_tick;
    wire [31:0] PC_In, PC_Out;
    wire [31:0] Instr;
    wire [31:0] ReadData1, ReadData2;
    wire [31:0] ImmExt;
    wire [31:0] SrcB;
    wire [31:0] ALUResult;
    wire [31:0] ReadData;
    wire [31:0] Result;
    wire Zero;
    wire [31:0] cache_mem_addr;
    wire cache_stall;
    wire [31:0] mem_instr_wire;
    wire final_stall = sw_stall | cache_stall;
    wire MemWrite, MemRead, ALUSrc, RegWrite, MemToReg, Branch, Jump;
    wire [1:0] ALUOp;
    wire [3:0] ALUControl;

    ClockDivider #(.MAX_COUNT(CPU_TICK_CYCLES - 1)) clk_div (
        .clk(clk),
        .reset(reset),
        .enable_tick(enable_tick)
    );

    wire [31:0] PCPlus4 = PC_Out + 4;
    wire [31:0] PCTarget = PC_Out + ImmExt;
    wire PCSrc = Jump | (Branch & Zero);
    assign PC_In = (PCSrc) ? PCTarget : PCPlus4;

    ProgramCounter pc_module (
        .clk(clk),
        .reset(reset),
        .en(enable_tick),
        .stall(final_stall),
        .NextPC(PC_In),
        .PC(PC_Out)
    );

    L1Cache icache (
        .clk(clk),
        .reset(reset),

        .cpu_addr(PC_Out),
        .cpu_instr(Instr),
        .stall_cpu(cache_stall),

        .mem_addr(cache_mem_addr),
        .mem_instr(mem_instr_wire),
        .mem_ready(1'b1)            // The backing ROM is combinational.
    );

    InstructionMemory imem (
        .Address(cache_mem_addr),
        .Instruction(mem_instr_wire)
    );

    ControlUnit control (
        .Opcode(Instr[6:0]),
        .Branch(Branch),
        .Jump(Jump),
        .MemRead(MemRead),
        .MemToReg(MemToReg),
        .MemWrite(MemWrite),
        .ALUSrc(ALUSrc),
        .RegWrite(RegWrite),
        .ALUOp(ALUOp)
    );

    wire RegWrite_gated = RegWrite & ~final_stall;

    RegisterFile reg_file (
        .clk(clk),
        .en(enable_tick),
        .RegWrite(RegWrite_gated),
        .ReadReg1(Instr[19:15]),
        .ReadReg2(Instr[24:20]),
        .WriteReg(Instr[11:7]),
        .WriteData(Result),
        .ReadData1(ReadData1),
        .ReadData2(ReadData2)
    );

    ImmGen imm_gen (
        .Instruction(Instr),
        .ImmExt(ImmExt)
    );

    assign SrcB = (ALUSrc) ? ImmExt : ReadData2;

    ALUDecoder alu_dec (
        .ALUOp(ALUOp),
        .Funct3(Instr[14:12]),
        .Funct7(Instr[30]),
        .Opcode(Instr[6:0]),
        .ALUControl(ALUControl)
    );

    ALU alu (
        .A(ReadData1),
        .B(SrcB),
        .ALUControl(ALUControl),
        .Result(ALUResult),
        .Zero(Zero)
    );

    (* ASYNC_REG = "TRUE" *) reg [7:0] switch_meta, switch_sync;
    always @(posedge clk) begin
        switch_meta <= switches;
        switch_sync <= switch_meta;
    end

    wire [31:0] ram_data;
    wire write_enable = MemWrite && enable_tick && !final_stall && !reset;
    wire ram_selected = ALUResult < 32'h100;
    reg [15:0] led_result;
    always @(posedge clk or posedge reset) begin
        if (reset)
            led_result <= 0;
        else if (write_enable && ALUResult == 32'h108)
            led_result <= ReadData2[15:0];
    end

    assign ReadData = ram_selected ? ram_data :
                      ALUResult == 32'h100 ? {28'b0, switch_sync[3:0]} :
                      ALUResult == 32'h104 ? {28'b0, switch_sync[7:4]} : 32'b0;

    DataMemory dmem (
        .clk(clk),
        .MemWrite(write_enable && ram_selected),
        .MemRead(MemRead),
        .Address(ALUResult),
        .WriteData(ReadData2),
        .ReadData(ram_data)
    );

    assign Result = Jump ? PCPlus4 : (MemToReg ? ReadData : ALUResult);

    assign DataAddr = led_result;

endmodule
