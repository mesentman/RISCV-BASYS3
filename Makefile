RTL := $(wildcard project_1.srcs/sources_1/new/*.v)
TB := project_1.srcs/sim_1/new
IVERILOG ?= iverilog
VVP ?= vvp

.PHONY: test
test:
	@set -eu; out=$$(mktemp); trap 'rm -f "$$out"' EXIT; \
	for entries in 4 16 256; do \
	    $(IVERILOG) -g2012 -s tb_L1Cache -Ptb_L1Cache.ENTRIES=$$entries -o "$$out" $(RTL) $(TB)/tb_L1Cache.v; \
	    $(VVP) "$$out"; \
	done; \
	for bench in 'RISCV_TB RISCV-TB' 'tb_alu_decode tb_alu_decode'; do \
	    set -- $$bench; \
	    $(IVERILOG) -g2012 -s "$$1" -o "$$out" $(RTL) $(TB)/"$$2".v; \
	    $(VVP) "$$out"; \
	done
