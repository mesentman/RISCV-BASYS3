# Basys 3 RISC-V core

A single-cycle 32-bit RISC-V core written in Verilog for the Digilent Basys 3. It implements a subset of RV32I. I added an instruction cache to work through what happens during a miss: the CPU has to hold its state, but the cache still needs to run so it can finish the fill.

## What runs on the board

The [instruction ROM](project_1.srcs/sources_1/new/InstructionMemory.v) loads a four-instruction counter loop:

```asm
    addi x1, x0, 0
    addi x2, x0, 1
loop:
    add  x1, x1, x2
    jal  x0, loop
```

The LEDs show the low 16 bits of the **program counter**, not the counter in `x1`. After startup, they alternate between `0x0008` and `0x000c`. The CPU takes a step on an enable pulse about six times per second; the cache runs on the full 100 MHz board clock. The stall switch pauses the CPU.

The core supports the RV32I register and immediate integer ALU instructions, plus `LW`, `SW`, `BEQ`, and `JAL`. Use aligned word accesses. The decoder has no illegal-instruction trap, so unsupported encodings can execute with unintended effects.

## Fetch and stalls

The [instruction cache](project_1.srcs/sources_1/new/L1Cache.v) is direct-mapped with 256 one-word lines by default. With the default geometry, for a byte address, bits `[9:2]` select the line and bits `[31:10]` are the tag. A valid tag match returns the cached instruction. On a miss, the cache latches the request address and uses that saved address for the fill when `mem_ready` goes high. While the fetch stalls, the [top level](project_1.srcs/sources_1/new/RISCV_Top.v) holds the PC and blocks register and data-memory writes.

The current ROM is combinational, so `mem_ready` is tied high in the top level. The delayed-memory case is tested at the cache interface; the board demo doesn't measure a cache speedup.

## Run the tests

From the repo root, with Icarus Verilog installed:

```sh
make test
```

- [`tb_L1Cache`](project_1.srcs/sim_1/new/tb_L1Cache.v) checks cold fills, later hits, a delayed response, and eviction at 4, 16, and 256 lines. Each run accesses two word addresses exactly one cache capacity apart.
- [`tb_alu_decode`](project_1.srcs/sim_1/new/tb_alu_decode.v) checks register and immediate shifts, XOR, and signed versus unsigned comparison at the decoder/ALU interface.
- [`RISCV_TB`](project_1.srcs/sim_1/new/RISCV-TB.v) runs the ROM loop through the integrated core and checks that `x1` increments, `x2` is 1, and the PC is at one of the two loop instructions when the test ends.

For Vivado, open [`project_1.xpr`](project_1.xpr) (saved with 2025.2). The project includes the cache and counter-loop benches. To run the ALU bench in Vivado, add `tb_alu_decode.v` as a simulation source and select it as the simulation top. To build for the board, use `RISCV_Top` as the design top, keep the [Basys 3 constraints](project_1.srcs/constrs_1/new/Basys3_Master.xdc) enabled, and generate the bitstream.
