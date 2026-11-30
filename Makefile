# ---------------------------------------------------------------
# Makefile - simulacion, lint y generacion de ROM (correr en WSL/Linux)
#   make lint                      lint del modulo TOP (por defecto: alu)
#   make sim TB=regfile_tb         compila y ejecuta un testbench
#   make sim TB=riscv_soc_tb TOP=riscv_soc ARGS=+trace    (con traza del PC)
#   make test                      TODA la regresion (modulos + top + diferencial contra el ISS)
#   make test-diff N=200           solo la prueba diferencial (N programas aleatorios)
#   make rom PROG=io_test          ensambla sw/io_test.s y genera rtl/boot_rom.sv (programa por defecto del HARDWARE)
#   make clean
# Al agregar modulos nuevos, anadelos a RTL_SRCS (los packages siempre primero).
# Las pruebas del top usan una ROM temporal en /tmp: NO tocan rtl/imem_rom.sv.
# ---------------------------------------------------------------
TOP      ?= alu
TB       ?= alu_tb
BOOTROM  ?= rtl/boot_rom.sv
N        ?= 100

RTL_PKGS := rtl/alu_pkg.sv rtl/rv32i_pkg.sv
RTL_SRCS := rtl/alu.sv rtl/regfile.sv rtl/imm_ext.sv rtl/main_dec.sv rtl/alu_dec.sv \
            rtl/branch_unit.sv rtl/lsu.sv rtl/controller.sv \
            rtl/imem_sync.sv rtl/dmem.sv rtl/datapath.sv rtl/riscv_single.sv rtl/riscv_soc.sv \
            rtl/sync2.sv rtl/uart_rx.sv rtl/uart_tx.sv rtl/boot_loader.sv rtl/imem_hw.sv rtl/boot_copy.sv $(BOOTROM) top/top_tn9k.sv

BUILD    := /tmp/rv32i_sc/$(TB)
VFLAGS   := -Wall -Wno-DECLFILENAME -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM

# --- Programas: ensamblar .s -> .hex -> ROM sintetizable ---
# Requiere:  sudo apt install binutils-riscv64-unknown-elf
RVAS    ?= riscv64-unknown-elf-as
RVOBJC  ?= riscv64-unknown-elf-objcopy
PROG    ?= io_test

.PHONY: lint build sim test test-core test-top test-demo test-diff test-boot rom clean
.PRECIOUS: sw/c/%.elf

lint:
	verilator --lint-only $(VFLAGS) --top-module $(TOP) $(RTL_PKGS) $(RTL_SRCS)

build:
	mkdir -p $(BUILD)
	verilator --binary --timing $(VFLAGS) --top-module $(TB) \
		$(RTL_PKGS) $(RTL_SRCS) tb/$(TB).sv -Mdir $(BUILD)

sim: build
	$(BUILD)/V$(TB) $(ARGS)

sw/%.hex: sw/%.s
	@mkdir -p /tmp/rv32i_sc
	@$(RVAS) -march=rv32i -mabi=ilp32 -o /tmp/rv32i_sc/$*.o $<
	@$(RVOBJC) -O binary -j .text /tmp/rv32i_sc/$*.o /tmp/rv32i_sc/$*.bin
	@python3 sw/bin2hex.py /tmp/rv32i_sc/$*.bin > $@

rom: sw/$(PROG).hex
	python3 sw/hex2boot.py sw/$(PROG).hex rtl/boot_rom.sv

# --- Programas en C (sw/c) ---
# Requiere:  sudo apt install gcc-riscv64-unknown-elf
#   make sw/c/c_io.imem.hex sw/c/c_io.dmem.hex     ->  luego:  py sw\upload.py COM5 sw\c\c_io.imem.hex --dmem sw\c\c_io.dmem.hex
RVCC      ?= riscv64-unknown-elf-gcc
CFLAGS_RV := -march=rv32i -mabi=ilp32 -ffreestanding -nostdlib -nostartfiles -fno-pic -mno-relax \
             -msmall-data-limit=0 -Wall -Wextra -fno-tree-loop-distribute-patterns
LDFLAGS_RV := -T sw/c/link.ld -Wl,--gc-sections
CDEPS     := sw/c/rt.c sw/c/crt0.S sw/c/link.ld sw/c/hw.h

sw/c/%_O0.elf: sw/c/%.c $(CDEPS)
	$(RVCC) $(CFLAGS_RV) -O0 sw/c/$*.c sw/c/rt.c sw/c/crt0.S $(LDFLAGS_RV) -lgcc -o $@

sw/c/%.elf: sw/c/%.c $(CDEPS)
	$(RVCC) $(CFLAGS_RV) -O2 sw/c/$*.c sw/c/rt.c sw/c/crt0.S $(LDFLAGS_RV) -lgcc -o $@
	@riscv64-unknown-elf-size $@

sw/c/%.imem.hex: sw/c/%.elf
	@mkdir -p /tmp/rv32i_sc
	riscv64-unknown-elf-objcopy -O binary -j .text $< /tmp/rv32i_sc/$(notdir $*).ibin
	python3 sw/bin2hex.py /tmp/rv32i_sc/$(notdir $*).ibin > $@

sw/c/%.dmem.hex: sw/c/%.elf
	@mkdir -p /tmp/rv32i_sc
	riscv64-unknown-elf-objcopy -O binary -j .rodata -j .data $< /tmp/rv32i_sc/$(notdir $*).dbin
	python3 sw/bin2hex.py /tmp/rv32i_sc/$(notdir $*).dbin > $@

# --- Programas multicapa ---
LCD_SRCS := sw/c/ili9486.c

sw/c/lcd_test.elf: sw/c/lcd_test.c $(LCD_SRCS) sw/c/ili9486.h sw/c/pacman_hw.h $(CDEPS)
	$(RVCC) $(CFLAGS_RV) -O2 -Isw/c sw/c/lcd_test.c $(LCD_SRCS) sw/c/rt.c sw/c/crt0.S $(LDFLAGS_RV) -lgcc -o $@
	@riscv64-unknown-elf-size $@

# --- Pac-Man ---
sw/c/pacman.elf: sw/c/pacman.c $(LCD_SRCS) sw/c/ili9486.h sw/c/pacman_hw.h $(CDEPS)
	$(RVCC) $(CFLAGS_RV) -O2 -Isw/c sw/c/pacman.c $(LCD_SRCS) sw/c/rt.c sw/c/crt0.S $(LDFLAGS_RV) -lgcc -o $@
	@riscv64-unknown-elf-size $@

# --- Arcade ---
ARCADE_SRCS := sw/c/main_menu.c sw/c/arcade_gfx.c sw/c/game_pacman.c \
               sw/c/game_tetris.c sw/c/game_invaders.c $(LCD_SRCS)

sw/c/arcade.elf: $(ARCADE_SRCS) sw/c/arcade.h sw/c/ili9486.h sw/c/pacman_hw.h $(CDEPS)
	$(RVCC) $(CFLAGS_RV) -O2 -Isw/c $(ARCADE_SRCS) sw/c/rt.c sw/c/crt0.S $(LDFLAGS_RV) -lgcc -o $@
	@riscv64-unknown-elf-size $@

# --- Regresion ---
TESTS := alu_tb:alu regfile_tb:regfile imm_ext_tb:imm_ext main_dec_tb:main_dec \
         alu_dec_tb:alu_dec uart_rx_tb:uart_rx branch_unit_tb:branch_unit lsu_tb:lsu mem_tb:lsu \
         riscv_soc_tb:riscv_soc

test: test-core test-top $(if $(wildcard tb/top_alu_demo_tb.sv),test-demo) $(if $(wildcard sw/difftest.py),test-diff) $(if $(wildcard tb/uart_boot_tb.sv),test-boot)

test-core:
	@for t in $(TESTS); do \
		$(MAKE) --no-print-directory sim TB=$${t%%:*} TOP=$${t##*:} 2>&1 \
		| grep -E "PASARON|EXITOSA|FALLO|errores|%Error|%Warning" || echo "$$t: SIN RESULTADO"; \
	done

test-top: sw/io_test.hex
	@mkdir -p /tmp/rv32i_sc
	@python3 sw/hex2boot.py sw/io_test.hex /tmp/rv32i_sc/rom_io.sv >/dev/null
	@$(MAKE) --no-print-directory sim TB=top_tn9k_tb TOP=top_tn9k BOOTROM=/tmp/rv32i_sc/rom_io.sv 2>&1 \
		| grep -E "PASARON|FAIL|errores|%Error|%Warning" || echo "top_tn9k_tb: SIN RESULTADO"

test-demo: sw/alu_demo.hex
	@mkdir -p /tmp/rv32i_sc
	@python3 sw/hex2boot.py sw/alu_demo.hex /tmp/rv32i_sc/rom_demo.sv >/dev/null
	@$(MAKE) --no-print-directory sim TB=top_alu_demo_tb TOP=top_tn9k BOOTROM=/tmp/rv32i_sc/rom_demo.sv 2>&1 \
		| grep -E "PASARON|FAIL|errores|%Error|%Warning" || echo "top_alu_demo_tb: SIN RESULTADO"

# Cargador UART: el testbench envia los flujos que genera sw/upload.py
test-boot: sw/boot_a.hex sw/boot_b.hex sw/io_test.hex
	@mkdir -p /tmp/rv32i_sc
	@python3 sw/hex2boot.py sw/io_test.hex /tmp/rv32i_sc/rom_boot.sv >/dev/null
	@python3 sw/upload.py --dump /tmp/rv32i_sc/s1.mem --imem sw/boot_a.hex --dmem sw/boot_a_data.hex --chunk 2 >/dev/null
	@python3 sw/upload.py --dump /tmp/rv32i_sc/s2.mem --imem sw/boot_b.hex >/dev/null
	@$(MAKE) --no-print-directory sim TB=uart_boot_tb TOP=top_tn9k BOOTROM=/tmp/rv32i_sc/rom_boot.sv \
		ARGS="+s1=/tmp/rv32i_sc/s1.mem +n1=$$(wc -l < /tmp/rv32i_sc/s1.mem) +s2=/tmp/rv32i_sc/s2.mem +n2=$$(wc -l < /tmp/rv32i_sc/s2.mem)" 2>&1 \
		| grep -E "PASARON|FAIL|errores|ERROR|%Error|%Warning" || echo "uart_boot_tb: SIN RESULTADO"

# Prueba diferencial: el RTL contra un simulador de referencia en Python (sw/rv32i_iss.py)
test-diff:
	@mkdir -p /tmp/rv32i_sc
	@$(MAKE) --no-print-directory build TB=core_dump_tb TOP=riscv_soc > /tmp/rv32i_sc/build_dump.log 2>&1 \
		|| { cat /tmp/rv32i_sc/build_dump.log; exit 1; }
	@python3 sw/difftest.py --bin /tmp/rv32i_sc/core_dump_tb/Vcore_dump_tb --rand $(N)

clean:
	rm -rf /tmp/rv32i_sc
