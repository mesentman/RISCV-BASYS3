`timescale 1ns / 1ps

module L1Cache (
    input wire clk,
    input wire reset,
    
    input wire [31:0] cpu_addr,
    output wire [31:0] cpu_instr,
    output wire stall_cpu,  
    
    output reg [31:0] mem_addr,
    input wire [31:0] mem_instr,
    input wire mem_ready
);

    parameter ENTRIES = 256;
    
    // For power-of-two sizes these constant operations reduce to bit slices.
    localparam TAG_WIDTH = $clog2((32'h3fffffff / ENTRIES) + 1);
    reg [31:0] data_array [0:ENTRIES-1];
    reg [TAG_WIDTH-1:0] tag_array  [0:ENTRIES-1];
    reg        valid_array [0:ENTRIES-1];
    
    localparam IDLESTATE = 1'b0;
    localparam STATE_FETCH = 1'b1;
    
    reg state;
    reg [31:0] miss_addr;
    integer i;

    wire [31:0] index = cpu_addr[31:2] % ENTRIES;
    wire [31:0] fill_index = miss_addr[31:2] % ENTRIES;
    wire [TAG_WIDTH-1:0] tag = cpu_addr[31:2] / ENTRIES;
    
    wire hit = valid_array[index] && (tag_array[index] == tag);

    assign cpu_instr = hit ? data_array[index] : 32'h00000013;
    assign stall_cpu = !hit;

    always @(posedge clk or posedge reset) begin
        if (reset) begin 
            state <= IDLESTATE;
            mem_addr <= 0;
            miss_addr <= 0;
            for (i = 0; i < ENTRIES; i = i + 1) begin
                valid_array[i] <= 0;
            end
        end 
        else begin
            case (state)
                IDLESTATE: begin
                    if (!hit) begin
                        miss_addr <= cpu_addr;
                        mem_addr <= cpu_addr;
                        state <= STATE_FETCH;
                    end
                end

                STATE_FETCH: begin
                    // mem_addr was registered on the preceding clock edge.
                    // mem_ready means mem_instr is valid for this request.
                    if (mem_ready) begin
                        data_array[fill_index] <= mem_instr;
                        tag_array[fill_index] <= miss_addr[31:2] / ENTRIES;
                        valid_array[fill_index] <= 1'b1;
                        state <= IDLESTATE;
                    end
                end
            endcase
        end
    end
endmodule
