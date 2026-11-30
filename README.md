# RV32I monociclo en Gowin Tang Nano 9K — Consola Arcade Multi-Juego

Implementación de un microprocesador **RISC-V RV32I de un solo ciclo** en una FPGA
Gowin GW1NR-9 (Sipeed Tang Nano 9K), basada en la microarquitectura monociclo del libro
*Digital Design and Computer Architecture, RISC-V Edition* (Harris & Harris), capítulo 7,
integrado en una consola portátil tipo Game Boy corriendo una **suite arcade en C puro**
con menú selector para **Pac-Man**, **Tetris** y **Space Invaders**.

> Todo el diseño del CPU es interno a la FPGA: los buses de 32 bits **no** salen a pines.
> Se exponen reloj, reset (S1), LEDs de estado, UART, 8 botones y un bus paralelo de 16 bits hacia la pantalla TFT ILI9486.

## Guía de Usuario: Consola Arcade RV32I

### Encendido y selección de juego

1. Conecta la consola a una fuente de alimentación USB-C de **5 V / 2 A** (cargador o *power bank*).
2. La pantalla se inicializará en negro en orientación horizontal (`480×320`) y mostrará el **Menú Principal** centrado (`224×288`).
3. Usa **Arriba / Abajo** (o **Select**) para desplazarte entre los tres títulos disponibles; en la parte inferior del menú verás los controles específicos del juego resaltado.
4. Presiona **Start** o **A** para iniciar el juego seleccionado.
5. Para regresar al menú principal desde cualquier juego, entra en pausa con **Start** (o desde la pantalla de *Game Over*) y presiona **Select**.

### Controles por juego

#### 1. Pac-Man (versión arcade clásica)
* **Cruceta (Arriba / Abajo / Izquierda / Derecha):** Mueve a Pac-Man por el laberinto. Incluye *buffering* de esquina para anticipar giros antes de llegar a una intersección.
* **Start / A (en Game Over):** Inicia una nueva partida.
* **Select (en Game Over):** Regresa al menú principal.
* **Reglas:** Come todas las pastillas (`10 pts`) evitando a **Blinky** (rojo), **Pinky** (rosa), **Inky** (cian) y **Clyde** (naranja). Las 4 super pastillas (`50 pts`) vuelven vulnerables a los fantasmas con combo creciente (`200` → `400` → `800` → `1600` pts).

#### 2. Tetris
* **Izquierda / Derecha:** Desplaza el tetrominó horizontalmente.
* **Abajo:** Caída rápida (*Soft Drop*).
* **Arriba:** Caída instantánea (*Hard Drop*).
* **A:** Rotar en sentido horario (con ajuste lateral *wall-kick*).
* **B:** Rotar en sentido antihorario.
* **Start:** Pausa / Reanuda la partida (en pausa, presiona **Select** para volver al menú).

#### 3. Space Invaders
* **Izquierda / Derecha:** Mueve la nave defensora a lo largo de la base.
* **A / B:** Dispara el láser hacia la formación enemiga.
* **Start:** Pausa / Reanuda la partida (en pausa, presiona **Select** para volver al menú).
* **Reglas:** Elimina las 4 filas de invasores antes de que desciendan hasta tu posición, aprovechando los 4 escudos destructibles para cubrirte de sus disparos.

#### Controles del sistema
* **Botón S1 (en la placa):** Reset por hardware del procesador (accesible mediante el orificio en la carcasa).

---

## Estado del Proyecto

| Bloque | Archivo | Estado |
|---|---|---|
| ALU de 32 bits | `rtl/alu.sv` | Hecho, probado en simulación |
| Banco de registros | `rtl/regfile.sv` | Hecho, probado en simulación |
| Extensor de inmediatos (I,S,B,J,U) | `rtl/imm_ext.sv` | Hecho, probado en simulación |
| Memoria de instrucciones (BSRAM) | `rtl/imem_hw.sv` / `rtl/imem_sync.sv` | Hecho y verificado en FPGA: **8192 palabras = 32 KiB** (16 bloques `SP` de Gowin) |
| Memoria de datos (BSRAM) | `rtl/dmem.sv` | Hecho y verificado en FPGA: **2048 palabras = 8 KiB** (4 bloques `SP`) |
| Decodificadores y Unidad de Control | `rtl/main_dec.sv`, `rtl/alu_dec.sv`, `rtl/controller.sv` | Hecho, probado en simulación y hardware |
| Unidad de ramas y LSU | `rtl/branch_unit.sv`, `rtl/lsu.sv` | Hecho, probado en simulación y hardware |
| Camino de datos y Núcleo RV32I | `rtl/datapath.sv`, `rtl/riscv_single.sv` | Hecho, verificado contra ISS en Python |
| Sistema SoC + MMIO LCD/Botones | `rtl/riscv_soc.sv` | Hecho y verificado en FPGA: bus paralelo 16-bit ILI9486 y 8 botones |
| Sincronizador de entradas | `rtl/sync2.sv` | Hecho, aplicado a los 8 botones externos |
| Programa por defecto y Cargador UART | `rtl/boot_rom.sv`, `rtl/boot_copy.sv`, `rtl/boot_loader.sv`, `sw/upload.py` | Hecho y verificado en placa |
| Top de la placa y restricciones | `top/top_tn9k.sv`, `constr/tn9k.cst`, `constr/tn9k.sdc` | Hecho y verificado en FPGA |
| Driver gráfico ILI9486 y Motor Arcade | `sw/c/ili9486.h`, `sw/c/ili9486.c`, `sw/c/pacman_hw.h`, `sw/c/arcade.h`, `sw/c/arcade_gfx.c` | Hecho y verificado en placa (`480×320`, RGB565) |
| Suite Arcade Multi-Juego en C | `sw/c/main_menu.c`, `sw/c/game_pacman.c`, `sw/c/game_tetris.c`, `sw/c/game_invaders.c` | Hecho y verificado en placa |

## Estructura del Repositorio

```
rv32i_sc/
├─ rtl/       Módulos del procesador y periféricos MMIO (sintetizables)
├─ top/       Top específico de la Tang Nano 9K (`top_tn9k.sv`)
├─ tb/        Testbenches para Verilator (solo simulación)
├─ sw/        Ensamblador (.s), scripts Python (`upload.py`, `bin2hex.py`, `rv32i_iss.py`)
│  └─ c/      Firmware en C:
│             ├─ arranque/runtime: `crt0.S`, `link.ld`, `rt.c`, `pacman_hw.h`
│             ├─ gráficos: `ili9486.h`, `ili9486.c`, `arcade.h`, `arcade_gfx.c`
│             └─ juegos y menú: `main_menu.c`, `game_pacman.c`, `game_tetris.c`, `game_invaders.c`, `lcd_test.c`
├─ constr/    Restricciones físicas (`tn9k.cst`) y de reloj (`tn9k.sdc`)
├─ docs/      Diagramas de bloques y documentación
└─ gowin/     Proyecto del IDE de Gowin (.gprj)
```

## Hardware y Asignación de Pines

* **Pantalla:** Módulo TFT 3.5" `480×320` controlador **`ILI9486`** en interfaz paralela de 16 bits (`DB0–DB15`, `CS`, `RS`, `WR`, `RST`), configurado en orientación horizontal (`MADCTL = 0x28`, RGB565). Alimentado desde el pin `5V` hacia un riel común en *perfboard*.
* **Botones:** 8 pulsadores táctiles de `12×12 mm` conectados a `GND` común en *perfboard* y a pines del **Banco 3 (`1.8 V`, `LVCMOS18`)** con `PULL_MODE=UP` interno y doble sincronización (`sync2`). **Nunca aplicar 3.3 V ni 5 V a estos pines.**
* **Reset:** Botón físico **S1** integrado en la Tang Nano 9K (pin 4, `LVCMOS18`), accesible mediante orificio en la carcasa.

| Señal | Pines del IC (Tang Nano 9K) | Estándar I/O | Nota |
|---|---|---|---|
| `clk` | `52` | `LVCMOS33` | Oscilador de 27 MHz (CPU a 6.75 MHz por defecto) |
| `rst_btn` | `4` | `LVCMOS18` | Botón S1 en placa, activo en bajo con pull-up |
| `led_board[5:0]` | `10, 11, 13, 14, 15, 16` | `LVCMOS18` | `[0]` latido, `[1]` reset, `[2]` carga UART, `[5:3]` vidas/estado |
| `uart_txd` / `uart_rxd` | `17` / `18` | `LVCMOS33` | UART vía depurador USB BL702 (`115200` baudios) |
| `lcd_db[0..3]` | `38, 37, 36, 39` | `LVCMOS33` | Bus datos paralelo LSB (retirar tarjeta microSD) |
| `lcd_db[4..11]` | `25, 26, 27, 28, 29, 30, 33, 34` | `LVCMOS33` | Bus datos paralelo |
| `lcd_db[12..15]` | `40, 35, 41, 42` | `LVCMOS33` | Bus datos paralelo MSB |
| `lcd_cs`, `lcd_rs` | `48`, `49` | `LVCMOS33` | Chip Select y Register Select (`DC`) |
| `lcd_wr`, `lcd_rst` | `31`, `32` | `LVCMOS33` | Write Strobe (pulso `>= 148 ns`) y Reset LCD |
| `btn[0..3]` | `79, 80, 81, 82` | `LVCMOS18` | Cruceta: Arriba, Abajo, Izquierda, Derecha (pull-up) |
| `btn[4..7]` | `83, 84, 85, 86` | `LVCMOS18` | Botones: A, B, Start, Select (pull-up) |

## Mapa de Memoria (Arquitectura Harvard)

* **Memoria de Instrucciones (`IMEM`):** `0x00000000` – `0x00007FFF` (`32 KiB`, `8192` palabras de 32 bits en BSRAM).
* **Memoria de Datos (`DMEM`) y Periféricos (MMIO):**

| Dirección | Registro | Acceso | Descripción |
|---|---|---|---|
| `0x00000000` – `0x00001FFF` | `RAM` | R/W | Memoria de datos de `8 KiB` (`2048` palabras) |
| `0xFFFFFFE0` | `REG_BTN` | R | Estado de los 8 botones (`1` = presionado) |
| `0xFFFFFFE4` | `REG_LCD_CTRL` | R/W | R: `[0]=busy` \| W: `[0]=cs_n`, `[1]=rs`, `[2]=rst_n` |
| `0xFFFFFFE8` | `REG_LCD_DATA` | W | Escribe `DB[15:0]` y dispara el pulso `lcd_wr` en hardware |
| `0xFFFFFFF8` | `REG_LEDS` | R/W | Registro de LEDs de depuración (`bits [2:0]` visibles en placa) |

## Compilación y Carga por UART

1. **Compilar la suite arcade en WSL** (genera `.imem.hex` para instrucciones y `.dmem.hex` para datos/constantes):
   ```bash
   make sw/c/arcade.imem.hex sw/c/arcade.dmem.hex
   ```
2. **Identificar puerto COM en Windows** (segundo puerto del depurador BL702):
   ```powershell
   py -m serial.tools.list_ports -v
   ```
3. **Subir a la FPGA por UART** (reemplaza `COMx` por tu puerto):
   ```powershell
   py sw\upload.py COMx sw\c\arcade.imem.hex --dmem sw\c\arcade.dmem.hex
   ```

## Referencias

* Harris & Harris, *Digital Design and Computer Architecture, RISC-V Edition*, cap. 7.
* Pittman, J. (2009), *The Pac-Man Dossier*.
* Documentación de Sipeed Tang Nano 9K y controlador Ilitek ILI9486.
