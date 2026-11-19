# ---------------------------------------------------------------
# Makefile - simulacion y lint con Verilator (correr en WSL/Linux)
#   make lint            -> lint del modulo TOP (por defecto: alu)
#   make sim             -> compila y ejecuta el testbench TB (por defecto: alu_tb)
#   make sim TB=regfile_tb TOP=regfile
#   make sim TB=riscv_soc_tb TOP=riscv_soc ARGS=+trace   (con traza del PC)
#   make test            -> regresion de todos los testbenches
#   make rom PROG=io_test -> ensambla sw/io_test.s y genera rtl/imem_rom.sv (hardware)
#   make test-top        -> regenera la ROM de io_test y prueba el top de la placa
#   make clean
# Al agregar modulos nuevos, anadelos a RTL_SRCS (el paquete siempre primero).
# ---------------------------------------------------------------
TOP      ?= alu
TB       ?= alu_tb

RTL_PKGS := rtl/alu_pkg.sv rtl/rv32i_pkg.sv
RTL_SRCS := rtl/alu.sv rtl/regfile.sv rtl/imm_ext.sv rtl/main_dec.sv rtl/alu_dec.sv rtl/controller.sv \
            rtl/imem.sv rtl/dmem.sv rtl/datapath.sv rtl/riscv_single.sv rtl/riscv_soc.sv \
            rtl/sync2.sv rtl/imem_rom.sv top/top_tn9k.sv

BUILD    := /tmp/rv32i_sc/$(TB)
VFLAGS   := -Wall -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM

.PHONY: lint sim test test-top rom clean

# --- Programas: ensamblar .s -> .hex  y  generar la ROM de hardware ---
# Requiere:  sudo apt install binutils-riscv64-unknown-elf
RVAS    ?= riscv64-unknown-elf-as
RVOBJC  ?= riscv64-unknown-elf-objcopy
PROG    ?= io_test

sw/%.hex: sw/%.s
	@mkdir -p /tmp/rv32i_sc
	$(RVAS) -march=rv32i -mabi=ilp32 -o /tmp/rv32i_sc/$*.o $<
	$(RVOBJC) -O binary -j .text /tmp/rv32i_sc/$*.o /tmp/rv32i_sc/$*.bin
	python3 sw/bin2hex.py /tmp/rv32i_sc/$*.bin > $@

rom: sw/$(PROG).hex
	python3 sw/hex2rom.py sw/$(PROG).hex rtl/imem_rom.sv

# Prueba del top real: regenera la ROM de io_test y simula (SOBRESCRIBE rtl/imem_rom.sv)
test-top:
	$(MAKE) --no-print-directory rom PROG=io_test
	$(MAKE) --no-print-directory sim TB=top_tn9k_tb TOP=top_tn9k

# Regresion: corre todos los testbenches. Anade aqui los nuevos "TB:TOP".
TESTS := alu_tb:alu regfile_tb:regfile imm_ext_tb:imm_ext main_dec_tb:main_dec \
         alu_dec_tb:alu_dec riscv_soc_tb:riscv_soc

test:
	@for t in $(TESTS); do \
		$(MAKE) --no-print-directory sim TB=$${t%%:*} TOP=$${t##*:} 2>&1 \
		| grep -E "PASARON|EXITOSA|FALLO|errores|%Error|%Warning" || echo "$$t: SIN RESULTADO"; \
	done

lint:
	verilator --lint-only $(VFLAGS) --top-module $(TOP) $(RTL_PKGS) $(RTL_SRCS)

sim:
	mkdir -p $(BUILD)
	verilator --binary --timing $(VFLAGS) --top-module $(TB) \
		$(RTL_PKGS) $(RTL_SRCS) tb/$(TB).sv -Mdir $(BUILD)
	$(BUILD)/V$(TB) $(ARGS)

clean:
	rm -rf /tmp/rv32i_sc
