# ---------------------------------------------------------------
# Makefile - simulacion y lint con Verilator (correr en WSL/Linux)
#   make lint            -> lint del modulo TOP (por defecto: alu)
#   make sim             -> compila y ejecuta el testbench TB (por defecto: alu_tb)
#   make sim TB=regfile_tb TOP=regfile
#   make clean
# Al agregar modulos nuevos, anadelos a RTL_SRCS (el paquete siempre primero).
# ---------------------------------------------------------------
TOP      ?= alu
TB       ?= alu_tb

RTL_PKGS := rtl/alu_pkg.sv rtl/rv32i_pkg.sv
RTL_SRCS := rtl/alu.sv rtl/regfile.sv rtl/imm_ext.sv

BUILD    := /tmp/rv32i_sc/$(TB)
VFLAGS   := -Wall -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL

.PHONY: lint sim clean

lint:
	verilator --lint-only $(VFLAGS) --top-module $(TOP) $(RTL_PKGS) $(RTL_SRCS)

sim:
	mkdir -p $(BUILD)
	verilator --binary --timing $(VFLAGS) --top-module $(TB) \
		$(RTL_PKGS) $(RTL_SRCS) tb/$(TB).sv -Mdir $(BUILD)
	$(BUILD)/V$(TB)

clean:
	rm -rf /tmp/rv32i_sc
