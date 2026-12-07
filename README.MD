# Basys 3 RISC-V core

A single-cycle 32-bit RISC-V core written in Verilog for the Digilent Basys 3. It implements a subset of RV32I. I added an instruction cache to work through what happens during a miss: the CPU has to hold its state, but the cache still needs to run so it can finish the fill.

## What runs on the board

Set SW3–SW0 to operand A and SW7–SW4 to operand B. Keep SW15 down to run. The low five LEDs show the unsigned sum. For example, setting SW7–SW0 to `0101_0011` gives 5 + 3 = 8, lighting LD3. The center button resets the CPU and clears the LEDs.

The [ROM](project_1.srcs/sources_1/new/InstructionMemory.v) loops over two loads, an add, a store, and a jump. RAM occupies byte addresses 0x000–0x0ff. Loads at 0x100 and 0x104 read A and B respectively, and a store at 0x108 latches the result onto the LEDs. The inputs pass through two synchronizer stages. The CPU samples the operands in successive instructions, so keep the switches steady for a loop (about 0.84 seconds).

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
- [`RISCV_TB`](project_1.srcs/sim_1/new/RISCV-TB.v) runs the calculator ROM with all 256 operand pairs and checks pause/resume and RAM isolation.

For Vivado, open [`project_1.xpr`](project_1.xpr) (saved with 2025.2). The project includes the cache and calculator benches. To run the ALU bench in Vivado, add `tb_alu_decode.v` as a simulation source and select it as the simulation top. To build for the board, use `RISCV_Top` as the design top, keep the [Basys 3 constraints](project_1.srcs/constrs_1/new/Basys3_Master.xdc) enabled, and generate the bitstream.
