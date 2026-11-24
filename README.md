# RV32I monociclo en Gowin Tang Nano 9K

Implementación de un microprocesador **RISC-V RV32I de un solo ciclo** en una FPGA
Gowin GW1NR-9 (Sipeed Tang Nano 9K), basada en la microarquitectura monociclo del libro
*Digital Design and Computer Architecture, RISC-V Edition* (Harris & Harris), capítulo 7.

> Todo el diseño es interno a la FPGA: los buses de 32 bits **no** salen a pines.
> Solo se exponen reloj, reset, LEDs y UART (ver [Pines](#pines)).

## Estado

| Bloque                         | Archivo                | Estado     |
|--------------------------------|------------------------|------------|
| ALU de 32 bits                 | `rtl/alu.sv`           | Hecho, probado en simulación |
| Banco de registros             | `rtl/regfile.sv`       | Hecho, probado en simulación |
| Extensor de inmediatos (I,S,B,J,U) | `rtl/imm_ext.sv`  | Hecho, probado en simulación |
| Memoria de instrucciones (BSRAM, síncrona) | `rtl/imem_hw.sv` (instancia de `dmem`) / `rtl/imem_sync.sv` (simulación) | Hecho: 4096 palabras = 16 KiB (parámetro `IMEM_WORDS`) |
| Memoria de datos (BSRAM, síncrona)  | `rtl/dmem.sv`    | Hecho: 8 KiB en el top (parámetro `RAM_WORDS` = 2048) |
| Decodificador principal (RV32I completo) | `rtl/main_dec.sv` | Hecho, probado en simulación |
| Decodificador de ALU           | `rtl/alu_dec.sv`       | Hecho, probado en simulación |
| Unidad de control              | `rtl/controller.sv`    | Hecha (verificada con el núcleo completo) |
| Decisión de ramas (6 tipos)    | `rtl/branch_unit.sv`   | Hecho, probado (24 800 casos con los flags reales de la ALU) |
| Carga/almacenamiento byte/half/word | `rtl/lsu.sv`      | Hecho, probado contra un modelo de memoria |
| Camino de datos                | `rtl/datapath.sv`      | Hecho |
| Núcleo                         | `rtl/riscv_single.sv`  | Hecho |
| Sistema (núcleo + memorias)    | `rtl/riscv_soc.sv`     | Hecho: **hito 1 superado** (`riscvtest` escribe 25 en [100]) |
| I/O mapeado a memoria (switches/LEDs) | `rtl/riscv_soc.sv` | Hecho, probado en simulación |
| Sincronizador de entradas      | `rtl/sync2.sv`         | Hecho |
| Programa por defecto del bitstream | `rtl/boot_rom.sv` (generado), `rtl/boot_copy.sv` | Hecho: ROM de lógica copiada a la memoria al encender |
| Cargador de programas por UART | `rtl/boot_loader.sv`, `rtl/uart_rx.sv`, `rtl/uart_tx.sv`, `sw/upload.py` | Hecho, probado en simulación (falta probar en la placa) |
| Top de la placa                | `top/top_tn9k.sv`      | Hecho; `io_test` verificado en la FPGA |

## Estructura

```
rv32i_sc/
├─ rtl/       Módulos del procesador (sintetizables)
│             alu_pkg.sv debe compilarse antes que alu.sv
├─ top/       Top específico de la placa (único archivo que toca pines)
├─ tb/        Testbenches (solo simulación, NO se añaden al proyecto de Gowin)
├─ sw/        Programas de prueba en ensamblador (.s) y sus .hex
├─ constr/    Restricciones: tn9k.cst (pines) y tn9k.sdc (reloj)
├─ docs/      Diagrama de bloques, tablas de control
└─ gowin/     Proyecto del IDE de Gowin (.gprj); impl/ se genera y se ignora
```

## Programa de prueba

`sw/riscvtest.s` / `sw/riscvtest.hex` (fig. 7.64 y 7.65 del libro): si el procesador funciona,
escribe 25 en la dirección 100. `python3 sw/rv32i_iss.py sw/riscvtest.hex` lo ejecuta en el
simulador de referencia en Python (RV32I completo).

## Memoria (hito 3)

Las memorias grandes de la FPGA (BSRAM) leen de forma **síncrona**, pero un monociclo necesita el dato en el mismo ciclo.
- **Instrucciones:** se entrega a la memoria la dirección del PC *siguiente*, así la instrucción llega registrada justo cuando el PC se actualiza. Sin costo en ciclos.
- **Datos:** la dirección de un load sale de la ALU en el mismo ciclo, así que el dato llega un ciclo después: **los loads tardan 2 ciclos** (el resto, 1). Los stores siguen en 1.

## Cargar programas por UART (sin resintetizar)

Un cargador en hardware (`boot_loader.sv`, con `uart_rx.sv` y `uart_tx.sv`) escribe en las memorias de
instrucciones y de datos mientras la CPU está detenida. Al encender corre el programa del bitstream;
al recibir un paquete, la CPU se detiene, y se suelta con la orden de ejecutar. Los LED de la placa:
[0] latido, [1] reset, [2] cargando.

```bash
make sw/io_echo.hex                                    # ensamblar un programa
py -m pip install pyserial                             # (una vez; en Windows)
py sw\upload.py COM5 sw\io_echo.hex                    # cargar y ejecutar
py sw\upload.py COM5 sw\prog.hex --dmem sw\datos.hex   # programa + datos en la RAM
```
El puerto COM es el segundo del depurador USB de la placa (el primero es JTAG). Desde WSL no se ve el
puerto sin `usbipd`: ejecuta `upload.py` con el Python de Windows. Protocolo: ver cabecera de `boot_loader.sv`.

## Programas en C (hito 4)

```bash
sudo apt install gcc-riscv64-unknown-elf              # una vez, en WSL
make sw/c/c_io.imem.hex sw/c/c_io.dmem.hex             # compila sw/c/c_io.c  (imem = codigo, dmem = constantes y datos)
py sw\upload.py COM5 sw\c\c_io.imem.hex --dmem sw\c\c_io.dmem.hex
```
- `sw/c/link.ld`: arquitectura Harvard. Código en la memoria de instrucciones (16 KiB, desde 0); `.rodata`, `.data`,
  `.bss` y la pila en la RAM de datos (8 KiB, desde 0; la pila arranca al final). Si cambias `WORDS` / `RAM_WORDS`, cambia `LENGTH` aquí.
- `sw/c/crt0.S`: pila, pone `.bss` a cero (la RAM conserva restos del programa anterior) y llama a `main`.
- `sw/c/hw.h`: registros de los periféricos (`SW_A`, `SW_B`, `LEDS`, `SW_OP`) y `HALT()`.
- `sw/c/rt.c`: `memcpy`, `memset`, `memmove`, `memcmp`. La multiplicación y la división las pone `libgcc` (software, RV32I no las tiene en hardware).
- `sw/c/t_c_lang.c`: prueba autoverificable de lo que genera el compilador (`make test-diff` la ejecuta a -O2 y -O0).
- Constantes y tablas (`const`) van a la RAM de datos: se cargan con `--dmem`. Sin `long long` en bucles críticos: es lento.

## Verificación (hito 2: RV32I completo)

`make test` ejecuta: pruebas unitarias de cada módulo, el top con `io_test` y `alu_demo`, y una
**prueba diferencial**: los mismos programas se ejecutan en el RTL y en un simulador de referencia
en Python (`sw/rv32i_iss.py`), comparando el PC de cada instrucción, los registros, la RAM y los LEDs.
Incluye programas dirigidos (`sw/t_*.s`) y programas aleatorios (`make test-diff N=200`).
No implementado: `ecall`, `ebreak`, `fence`, CSR (se ejecutan como `nop`) ni accesos desalineados.

## Programas y ROM de hardware

El programa por defecto del bitstream es una pequeña ROM de **lógica** generada (sin inicializar ninguna memoria, porque GowinSynthesis no infiere BSRAM en una RAM inicializada y escribible); un circuito la copia a la memoria de instrucciones una vez al encender:

```bash
sudo apt install binutils-riscv64-unknown-elf      # ensamblador RISC-V (una vez)
make rom PROG=io_test       # sw/io_test.s -> sw/io_test.hex -> rtl/boot_rom.sv  (programa por defecto del HARDWARE, max. 512 palabras)
make test                   # regresión completa (las pruebas del top usan ROM temporal: no tocan imem_rom.sv)
```

`rtl/imem_rom.sv` es un archivo generado: no se edita a mano. En el proyecto de Gowin se añade
**`imem_hw.sv`, `boot_copy.sv` y `boot_rom.sv` y NO `imem_sync.sv`** (este último, con `$readmemh`, es solo para los testbenches).

Programas disponibles en `sw/`:

| Programa | Qué hace |
|---|---|
| `io_test.s`  | LEDs = SW_A + SW_B |
| `alu_demo.s` | LEDs = A `<op>` B, con la operación elegida en los 4 DIP de OP: 0 add, 1 sub, 2 and, 3 or, 4 xor, 5 sll, 6 srl, 7 sra, 8 slt, 9 sltu (>9 → 0) |
| `riscvtest.s` | Prueba del libro: escribe 25 en la dirección 100 (solo simulación) |

## Mapa de memoria de datos

| Dirección    | Periférico        | Acceso |
|--------------|-------------------|--------|
| `0x00000000` | RAM (64 palabras) | R/W    |
| `0xFFFFFFF0` | DIP switches A    | R (bits 7:0) |
| `0xFFFFFFF4` | DIP switches B    | R (bits 7:0) |
| `0xFFFFFFF8` | LEDs (9 bits)     | R/W (bits 8:0) |
| `0xFFFFFFFC` | DIP de operación  | R (bits 3:0) |

## Flujo de trabajo

1. Escribir el módulo en `rtl/` (VS Code).
2. Escribir su testbench autoverificable en `tb/` y simular.
3. Integrar en el núcleo y probar programas completos en simulación.
4. Sintetizar, place & route y programar desde el IDE de Gowin.
5. Depurar en hardware con LEDs (y UART más adelante).

No se pasa al siguiente paso hasta que el anterior pase en simulación.

## Simulación y lint

Se hace en **WSL (Debian)** con Verilator 5.x (`sudo apt install verilator make g++ gtkwave`).
Gowin EDA se usa solo en Windows para síntesis y programación.

```bash
make lint                       # lint del módulo TOP (por defecto: alu)
make sim                        # compila y ejecuta tb/alu_tb.sv
make sim TB=regfile_tb TOP=regfile
make test                       # regresión: todos los testbenches
make sim TB=riscv_soc_tb TOP=riscv_soc ARGS=+trace   # procesador completo con traza del PC
make clean
```

Al agregar módulos, añádelos a `RTL_SRCS` en el `Makefile` (el paquete siempre primero).
La salida de la compilación va a `/tmp/rv32i_sc` (disco de WSL, más rápido que `/mnt/c`).
Salida esperada de la ALU: `ALU: TODAS LAS PRUEBAS PASARON`.

## Proyecto en el IDE de Gowin

1. File → New → FPGA Design Project, ubicación `gowin/`.
2. Dispositivo: **GW1NR-LV9QN88PC6/I5**, versión C (confirmar en la placa).
3. Project → Configuration → Synthesize → lenguaje **SystemVerilog 2017**.
4. Añadir archivos **por referencia** (sin copiarlos), con los packages primero
   (`alu_pkg.sv`, `rv32i_pkg.sv`): `rtl/*.sv` **excepto `imem_sync.sv`**, `top/top_tn9k.sv`,
   y `constr/tn9k.cst` / `constr/tn9k.sdc`.
5. No añadir nada de `tb/`.
6. Marcar `top_tn9k` como Top Module.

## Pines

Reloj de 27 MHz en la placa. Pines usados (**verificar contra el esquemático oficial**):

| Señal     | Pin | Estándar  | Nota                      |
|-----------|-----|-----------|---------------------------|
| `clk`     | 52  | LVCMOS33  | Oscilador de 27 MHz       |
| `rst_n`   | 4   | LVCMOS18  | Botón S1                  |
| `led[5:0]`| 10, 11, 13, 14, 15, 16 | LVCMOS18 | LEDs integrados, activos en bajo |
| `uart_tx` | 17  | LVCMOS33  | UART vía BL702            |

Para pines externos del header, usar los de bancos 1 y 2 (3.3 V). Los del banco 3 son de **1.8 V**.

## Convenciones

- `always_comb` / `always_ff`, tipos `logic`, un solo reloj, reset síncrono.
- Los módulos de `rtl/` no conocen el hardware físico: la inversión para LEDs activos en bajo
  se hace solo en `top/top_tn9k.sv`.
- Flags de la ALU en lógica positiva.
- Cada módulo tiene su testbench con resultado `PASS/FAIL`.

## Referencias

- Harris & Harris, *Digital Design and Computer Architecture, RISC-V Edition*, cap. 7.
- Documentación de la Tang Nano 9K (Sipeed) y Gowin EDA User Guide.
