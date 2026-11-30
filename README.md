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
| Memoria de instrucciones (BSRAM, síncrona) | `rtl/imem_hw.sv` (síntesis: primitivas `SP` de Gowin; bajo Verilator: instancia de `dmem`) / `rtl/imem_sync.sv` (simulación) | Hecho y verificado en la FPGA: 4096 palabras = 16 KiB = 8 bloques BSRAM (parámetro `IMEM_WORDS`, múltiplo de 2048) |
| Memoria de datos (BSRAM, síncrona)  | `rtl/dmem.sv`    | Hecho, verificada en la FPGA: 8 KiB en el top (parámetro `RAM_WORDS` = 2048), 4 bloques BSRAM inferidos |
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
| Cargador de programas por UART | `rtl/boot_loader.sv`, `rtl/uart_rx.sv`, `rtl/uart_tx.sv`, `sw/upload.py` | Hecho, probado en simulación y **en la placa** (`upload.py`) |
| Top de la placa                | `top/top_tn9k.sv`      | Hecho; verificado en la FPGA: `io_test`, `alu_demo`, carga por UART, `t_bank` y `c_io` |
| Programas en C                 | `sw/c/`                | `c_io` verificado en la FPGA; `c_suma`, `c_mul`, `c_counter` y `t_c_lang` pendientes de verificar en la placa (ver [Verificación del compilador](#verificación-del-compilador-en-la-placa)) |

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

## Síntesis en Gowin: BSRAM de la memoria de instrucciones

**Problema:** con `IMEM_WORDS` mayor que 512, GowinSynthesis no infería BSRAM para la memoria de
instrucciones: la implementaba con registros y fallaba con `ERROR (RP0001): The number(15926) of DFF in the
design exceeds the resource limit(6693)`. Con 512 palabras la mapeaba a RAM distribuida (LUTs, 256 `RAM16S4`),
sin error pero sin escalar. La RAM de datos (`dmem`) sí se infería bien; el síntoma era siempre el aviso
`IF0007` (`syn_ramstyle` no aplicable). Matriz de pruebas (IMEM / RAM de datos → DFF): 512/512 → 443 (pasa);
2048/2048 → 15 933; 4096/2048 → 15 926; 4096/512 → 15 926. Es decir, la culpable era la imem, no la RAM de datos.

**Solución:** `rtl/imem_hw.sv` instancia directamente la primitiva `SP` de Gowin (un bloque de 2048 × 8 bits
por banco y por carril de byte; 4 carriles por cada banco de 2048 palabras; el banco se selecciona con `CE` y la
salida se elige con el bit de banco registrado). Bajo Verilator (`` `ifdef VERILATOR ``) sigue siendo una instancia de
`dmem`, de modo que `make test` no cambia. `IMEM_WORDS` debe ser múltiplo de 2048 en hardware.

**Resultado** (4096 palabras de imem + 2048 de RAM de datos):

| Recurso | Uso |
|---|---|
| Registros (FF) | 415 / 6693 (7 %) |
| Lógica (LUT/ALU) | 2001 / 8640 (24 %) |
| SSRAM (banco de registros) | 32 `RAM16S4` |
| BSRAM | 12 `SP` / 26 (47 %): 8 de instrucciones + 4 de datos |

**Ajuste del IDE necesario:** los DIP `sw_b[3:1]` usan los pines 54, 55 y 56, que son de configuración (SSPI).
Hay que marcar **Project → Configuration → Place & Route → Dual-Purpose Pin → "Use SSPI as regular IO"**; si no,
el place & route falla con `PR2017`. (La Tang Nano 9K arranca desde su flash por MSPI, así que no afecta al arranque.)

## Cargar programas por UART (sin resintetizar)

Un cargador en hardware (`boot_loader.sv`, con `uart_rx.sv` y `uart_tx.sv`) escribe en las memorias de
instrucciones y de datos mientras la CPU está detenida. Al encender corre el programa del bitstream;
al recibir un paquete, la CPU se detiene, y se suelta con la orden de ejecutar. Los LED de la placa:
[0] latido, [1] reset, [2] cargando.

```bash
make sw/io_echo.hex                                    # ensamblar un programa
py -m pip install pyserial                             # (una vez; en Windows)
py sw\upload.py COM5 sw\io_echo.hex                    # cargar y ejecutar (COM5 es un ejemplo)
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
- No hay libc: ni `printf`/`println` ni `malloc`. La única salida por ahora son los 9 LEDs (`LEDS = valor`).
- Las variables globales inicializadas (`.data`) **requieren subir el `.dmem.hex`**, y el arranque no las reinicializa:
  tras un reset con S1 conservan el último valor hasta volver a subir el programa.
- Hay que identificar el puerto UART correcto: la placa expone dos COM (el BL702 es un depurador de dos interfaces);
  lista los puertos con `py -m serial.tools.list_ports -v` y cierra cualquier otro programa que use el puerto.

Programas en C disponibles en `sw/c/`:

| Programa | Qué hace | Resultado esperado en los LEDs |
|---|---|---|
| `c_io.c` | LEDs = SW_A + SW_B | A=3, B=5 → 8 (verificado en la FPGA) |
| `c_suma.c` | `suma = x + y` con `x = 5`, `y = 6` (globales en `.data`, necesita `--dmem`) | 11 = `0b000001011` |
| `c_mul.c` | `x`, `y` = DIP A y B; `mul = x * y` (libgcc); LED 0 = (`mul != 10`) | A×B = 10 (2×5, 1×10) → apagado; otro (3×3) → encendido |
| `c_counter.c` | Contador binario, ~0,5 s por paso a 6,75 MHz | cuenta 0, 1, 2, … en binario |
| `t_c_lang.c` | Autoprueba del compilador (ver abajo) | `0x1FF` = todo bien |

### Verificación del compilador en la placa

`t_c_lang.c` comprueba multiplicación y división (libgcc), desplazamientos, conversiones de tamaño y signo,
aritmética de 64 bits, recursión, `switch` con tabla de saltos, structs grandes (`memcpy`/`memset`/`memcmp`),
`.rodata`, `.data` y `.bss` (la RAM puede traer basura del programa anterior). Su resultado en los LEDs
(el bit 8 queda encendido en ambos casos; lo que distingue el resultado son los bits 7:0):
**`0x1FF`** (los 9 LEDs encendidos) = todo bien; en cualquier otro caso (`0x100 | línea`) los bits 7:0 son el
número de línea de la **primera comprobación que falló** (`sed -n NNp sw/c/t_c_lang.c`; el archivo tiene menos de 255
líneas, así que nunca se confunde con el éxito).

Procedimiento recomendado (de menor a mayor):

```bash
make test-diff                                        # simulación: t_c_lang a -O2 y -O0 contra el ISS de Python
make sw/c/t_c_lang.imem.hex sw/c/t_c_lang.dmem.hex    # -O2
make sw/c/t_c_lang_O0.imem.hex sw/c/t_c_lang_O0.dmem.hex   # -O0
```
```
py sw\upload.py COMx sw\c\t_c_lang.imem.hex --dmem sw\c\t_c_lang.dmem.hex       # esperado: LEDs = 0x1FF
py sw\upload.py COMx sw\c\t_c_lang_O0.imem.hex --dmem sw\c\t_c_lang_O0.dmem.hex # esperado: LEDs = 0x1FF
py sw\upload.py COMx sw\c\c_counter.imem.hex                                       # cuenta en binario
```

`t_c_lang` ocupa unas 1408 palabras de instrucciones a -O2 y 1658 a -O0: **ambas caben en el banco 0** de la imem
(< 2048 palabras), así que no ejercitan el banco 1. Esa parte la cubre `sw/t_bank.hex` (salta a la palabra 2048
y escribe `0x55` en los LEDs).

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
6. Programas en C: compilar en WSL, subir con `sw/upload.py` desde Windows.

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
| `rst_btn` | 4   | LVCMOS18  | Botón S1                  |
| `led[5:0]`| 10, 11, 13, 14, 15, 16 | LVCMOS18 | LEDs integrados, activos en bajo |
| `uart_txd`| 17  | LVCMOS33  | UART vía BL702 (FPGA → PC) |
| `uart_rxd`| 18  | LVCMOS33  | UART vía BL702 (PC → FPGA) |

Para pines externos del header, usar los de bancos 1 y 2 (3.3 V). Los del banco 3 son de **1.8 V**.

## Siguiente: Pac-Man (rama `feature/pacman`)

Objetivo: un producto completo tipo Game Boy (pantalla, botones, caja de madera de 5 mm cortada a láser) con
Pac-Man escrito en C sobre este procesador. Fecha límite: martes 1 de diciembre de 2026. Alcance mínimo: Pac-Man
jugable; el sonido, la batería interna y la caja son opcionales según el tiempo que quede.

### Decisiones de hardware (actualizado el 28 de noviembre)

| Tema | Decisión |
|---|---|
| Pantalla | Módulo **3.5" 480×320 para Arduino Mega2560** ("HVGA", serigrafía `ILI9486`). **Bus paralelo de 16 bits** (DB0–DB15, WR, RS, CS, RST); el conector de 36 pines no trae RD ni luz de fondo, así que es solo escritura y el brillo no se controla. Los anuncios del mismo modelo dicen "ILI9486/ILI9488": **controlador por verificar** al hacer la inicialización |
| Medidas (medidas por ti) | PCB 96.54 × 60.40 mm; vidrio 82.86 × 54.42 mm. Área activa típica de este modelo (de anuncios, no medida): 73.44 × 48.96 mm |
| Niveles | Trae chips de nivel 245 y regulador a bordo; los anuncios dicen que admite lógica de 3.3 V y se alimenta por los pines `5V` |
| Video | **Sin motor de video.** El CPU escribe el bus paralelo por registros mapeados en memoria (comando y dato de 16 bits); un pulso de WR por píxel, empezando conservadores: WR de ≥ 148 ns |
| Juego | **224×288 a 1:1** (laberinto 28×36 tiles de 8×8) centrado; orientación **vertical** (320×480) |
| Botones | 8 pulsadores 12×12 mm con tapa de Ø11.6 mm (cruz, A, B, Start, Select) + un botón de reset, activos en bajo con pull-up interno; antirrebote en hardware con `sync2` |
| Zumbador | Opcional (prioridad baja); tipo por verificar |
| Alimentación | USB-C de la Tang Nano; el pin `5V` del header alimenta el módulo. Usar un cargador o power bank de 5 V y 2 A, no un puerto USB de PC |
| Montaje | Sin PCB propia: perfboard con botones y rieles de 5 V y GND; Tang Nano 9K boca abajo (pines arriba); jumpers hembra-hembra a la pantalla y macho-hembra a la perfboard |

### Pines propuestos

Se eligieron revisando el esquemático oficial de la Tang Nano 9K (J5 y J6 son los dos headers de 24 pines).
Se **evitan** los pines 68 a 75 (están cableados al HDMI de la placa, con resistencias de 49.9 Ω y capacitores), los
54 a 57 (pines de configuración) y la microSD (36 a 39) **debe estar sin tarjeta**. Los botones usan el banco 3 (1.8 V,
`LVCMOS18`) porque solo se conectan a GND con pull-up interno: **nunca les apliques 3.3 V**.

| Señal | Pines (número de pin del IC) |
|---|---|
| Datos LCD DB0 a DB15 (3.3 V, J5 posiciones 1 a 16) | 38, 37, 36, 39, 25, 26, 27, 28, 29, 30, 33, 34, 40, 35, 41, 42 (en ese orden) |
| LCD: CS, RS (DC), WR, RST (3.3 V, J6) | 48, 49, 31, 32 |
| LCD: alimentación | `5V` y `GND` del header J6, repartidos por la perfboard hacia los dos pines `5V` y los dos `GND` del LCD |
| Botones (1.8 V, J6): arriba, abajo, izquierda, derecha | 79, 80, 81, 82 |
| Botones (1.8 V, J6): A, B, Start, Select | 83, 84, 85, 86 |
| Reset externo (3.3 V) | 77 |
| Zumbador (3.3 V, opcional) | 63 |

Notas de cableado: el header de la Tang Nano solo tiene **un** pin `GND` (J6, junto a `3V3`), así que la perfboard
debe actuar como riel común de GND (y de 5 V) para el LCD, los botones y el zumbador. Con la placa boca abajo no se
alcanzan los botones S1 y S2 ni los LED: por eso el reset es externo.

### Verificación antes de conectar señales

1. Con la Tang Nano sola y por USB: el pin `5V` del header debe medir ~5 V. Comprobar con el multímetro que `5V` y `GND` no estén en corto.
2. Conectar solo `5V` y `GND` al LCD (sin señales): la luz de fondo se enciende. Medir la corriente en serie (esperada < 200 mA; si pasa de 300 mA, parar).
3. Con el LCD alimentado, medir en un chip 245 (U2, U3 o U4) el voltaje de su pin de alimentación: debe ser 3.3 V. Si es 5 V, las señales de 3.3 V del FPGA podrían no ser reconocidas.
4. Zumbador: medir la resistencia con el multímetro (abierto = piezo; de 8 a 40 Ω = magnético) y probar con 3.3 V (tono continuo = activo).

### Plan por días (sábado 28 de noviembre al martes 1 de diciembre)

1. **Hoy y mañana (sábado y domingo):** armar el hardware y las verificaciones; en el RTL, bus paralelo del LCD (registros comando y dato), registro de botones y salida del zumbador. Inicializar el LCD y dibujar un rectángulo de color (punto de decisión).
2. **Domingo y lunes:** lógica de Pac-Man en C (laberinto, movimiento, puntos, fantasmas) con una capa de dibujo (`tile_set`, `sprite_set`, `buttons`) probada en el PC.
3. **Martes:** integrar, probar, y la caja solo si el tiempo alcanza. Si el LCD se atora, plan B: terminar el juego con salida por UART en una terminal del PC.

Prioridad si falta tiempo: 1) imagen en el LCD; 2) Pac-Man se mueve con los botones; 3) puntos y fantasmas; 4) sonido; 5) caja.

Antes de quitar los DIP y los LED externos hay que terminar las pruebas del compilador, porque las usan.

## Convenciones

- `always_comb` / `always_ff`, tipos `logic`, un solo reloj, reset síncrono.
- Los módulos de `rtl/` no conocen el hardware físico: la inversión para LEDs activos en bajo
  se hace solo en `top/top_tn9k.sv`.
- Flags de la ALU en lógica positiva.
- Cada módulo tiene su testbench con resultado `PASS/FAIL`.

## Referencias

- Harris & Harris, *Digital Design and Computer Architecture, RISC-V Edition*, cap. 7.
- Documentación de la Tang Nano 9K (Sipeed) y Gowin EDA User Guide.
