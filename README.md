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
| Memoria de instrucciones       | `rtl/imem.sv`          | Pendiente  |
| Memoria de datos               | `rtl/dmem.sv`          | Pendiente  |
| Decodificador principal        | `rtl/main_dec.sv`      | Pendiente  |
| Decodificador de ALU           | `rtl/alu_dec.sv`       | Pendiente  |
| Camino de datos / controlador  | `rtl/datapath.sv`      | Pendiente  |
| Núcleo                         | `rtl/riscv_single.sv`  | Pendiente  |
| Top de la placa                | `top/top_tn9k.sv`      | Pendiente  |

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
escribe 25 en la dirección 100. `python3 sw/ref_iss.py sw/riscvtest.hex` lo ejecuta en un
modelo de referencia en Python (sirve como "respuesta correcta" para comparar con el RTL).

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
make clean
```

Al agregar módulos, añádelos a `RTL_SRCS` en el `Makefile` (el paquete siempre primero).
La salida de la compilación va a `/tmp/rv32i_sc` (disco de WSL, más rápido que `/mnt/c`).
Salida esperada de la ALU: `ALU: TODAS LAS PRUEBAS PASARON`.

## Proyecto en el IDE de Gowin

1. File → New → FPGA Design Project, ubicación `gowin/`.
2. Dispositivo: **GW1NR-LV9QN88PC6/I5**, versión C (confirmar en la placa).
3. Project → Configuration → Synthesize → lenguaje **SystemVerilog 2017**.
4. Añadir archivos **por referencia** (sin copiarlos): `rtl/*.sv` (con `alu_pkg.sv` primero),
   `top/*.sv`, y `constr/*.cst` / `constr/*.sdc`.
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
