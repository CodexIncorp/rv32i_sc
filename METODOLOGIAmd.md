# Metodología de Desarrollo del Sistema Embebido en FPGA (Consola Arcade RV32I)

El desarrollo del proyecto se estructuró bajo un enfoque iterativo de codiseño hardware/software (*Hardware/Software Co-Design*) dividido en cinco fases secuenciales, asegurando la verificación funcional de cada bloque antes de avanzar a la siguiente etapa de integración.

---

## Fase 1: Diseño y Verificación del Procesador RISC-V (RV32I) en Simulación

1. **Especificación de la Microarquitectura:**
   * Se tomó como referencia la arquitectura monociclo de 32 bits definida por Harris & Harris (*Digital Design and Computer Architecture, RISC-V Edition*, cap. 7), implementando en SystemVerilog (`SystemVerilog-2017`) los bloques fundamentales: unidad aritmético-lógica (`alu.sv`), banco de 32 registros (`regfile.sv`), extensor de inmediatos para formatos I, S, B, J y U (`imm_ext.sv`), unidad de saltos condicionales (`branch_unit.sv`), unidad de carga y almacenamiento con soporte de byte, media palabra y palabra (`lsu.sv`), y unidad de control (`main_dec.sv`, `alu_dec.sv`, `controller.sv`).
2. **Adaptación de Memorias a Bloques BSRAM Síncronos:**
   * Dado que las memorias embebidas (BSRAM) de la FPGA Gowin GW1NR-9 operan de forma síncrona, se diseñó la lectura de instrucciones anticipando la dirección del contador de programa siguiente (`imem_addr`) para evitar penalizaciones de ciclos en el camino crítico de búsqueda (*fetch*), y se instanciaron directamente primitivas `SP` (`imem_hw.sv`) para garantizar la inferencia correcta de recursos sin agotar los flip-flops (DFF) de lógica distribuida.
3. **Verificación Diferencial:**
   * Cada módulo fue sometido a bancos de pruebas autoverificables (*testbenches*) en **Verilator**. Posteriormente, el sistema completo (`riscv_soc.sv`) se validó mediante simulación diferencial contra un simulador de referencia de conjunto de instrucciones (ISS) escrito en Python (`rv32i_iss.py`), comparando ciclo a ciclo el estado del `PC`, registros internos, memoria de datos y salidas periféricas.

---

## Fase 2: Integración en FPGA, Carga Dinámica y Toolchain en C

1. **Síntesis y Restricciones Físicas:**
   * Se creó el módulo superior específico para la tarjeta Sipeed Tang Nano 9K (`top_tn9k.sv`) junto con sus archivos de asignación de pines (`tn9k.cst`) y restricciones temporales (`tn9k.sdc`), configurando el divisor de reloj del núcleo a $6.75\text{ MHz}$ (a partir del oscilador base de $27\text{ MHz}$) y el circuito de reinicio sincronizado (*Power-On Reset* + botón S1).
2. **Cargador de Programas por UART:**
   * Para agilizar las pruebas sin requerir resíntesis del *bitstream* en cada modificación de software, se implementó un cargador en hardware (`boot_loader.sv`, `uart_rx.sv`, `uart_tx.sv`) que detiene el núcleo (`cpu_hold`), recibe los volcados binarios de instrucciones y datos desde el computador a $115200\text{ baudios}$ (`upload.py`) y libera la ejecución tras completar la transferencia.
3. **Entorno de Compilación Cruzada (*Bare-Metal*):**
   * Se configuró una cadena de herramientas GCC para arquitectura `rv32i` / ABI `ilp32` (`riscv64-unknown-elf-gcc`), definiendo un *linker script* de arquitectura Harvard (`link.ld`), una rutina de arranque en ensamblador (`crt0.S`) que inicializa el puntero de pila (`SP`) y limpia la sección `.bss`, y funciones mínimas de soporte en tiempo de ejecución (`rt.c`).

---

## Fase 3: Diseño e Integración del Hardware Periférico

1. **Interfaz Paralela de 16 bits para Pantalla TFT:**
   * Se seleccionó un módulo TFT de $3.5\text{ pulgadas}$ ($480\times 320\text{ píxeles}$) basado en el controlador **ILI9486**, operando en modo paralelo de 16 bits (`DB0`–`DB15`, `CS`, `RS`, `WR`, `RST`) a $3.3\text{ V}$ con alimentación desde el riel de $5\text{ V}$.
   * Se descartó el uso de un *framebuffer* completo en hardware debido a la restricción de memoria interna de la FPGA ($320 \times 480 \times 2\text{ bytes} = 307.2\text{ KiB}$ frente a los $468\text{ Kbit}$ de BSRAM disponibles). En su lugar, se implementó un controlador mapeado en memoria (MMIO) en `riscv_soc.sv` (`0xFFFFFFE4` y `0xFFFFFFE8`) que genera pulsos de escritura (`WR`) con duración controlada en ciclos de reloj ($\ge 148\text{ ns}$).
2. **Interfaz de Controles Físicos y Acondicionamiento:**
   * Se integraron 8 pulsadores táctiles (cruceta de 4 direcciones, `A`, `B`, `Start` y `Select`) sobre una placa perforada (*perfboard*) con riel común de tierra (`GND`).
   * Las señales se conectaron al Banco 3 de la FPGA (`LVCMOS18`, $1.8\text{ V}$) activando las resistencias *pull-up* internas (`PULL_MODE=UP`) y pasando cada entrada por sincronizadores de doble etapa (`sync2.sv`) para mitigar metaestabilidad y rebotes mecánicos, exponiendo su lectura en la dirección `0xFFFFFFE0`.

---

## Fase 4: Desarrollo del Controlador Gráfico y Suite Arcade en C

1. **Driver de Bajo Nivel y Orientación Horizontal:**
   * Se desarrolló la biblioteca `ili9486.c` / `ili9486.h` para inicializar el panel en formato de color `RGB565` (`COLMOD = 0x55`) y orientación horizontal (`MADCTL = 0x28`), centrando un área lógica de juego de $224\times 288\text{ píxeles}$ ($28\times 36$ *tiles* de $8\times 8$) dentro de la resolución nativa de $480\times 320$.
   * Se validó la etapa física mediante un programa de diagnóstico (`lcd_test.c`) que comprobó el orden de colores, coordenadas y lectura simultánea de los 8 botones.
2. **Arquitectura Modular de Software y Escalado de Memoria:**
   * Se diseñó un núcleo gráfico compartido (`arcade_gfx.c`, `arcade.h`) con fuente tipográfica de $8\times 8$ (`1 bpp`), descompresión al vuelo de *sprites* y *tiles* (`2 bpp`) y un generador pseudoaleatorio (`xorshift32`), sobre el cual se construyeron el menú selector (`main_menu.c`) y tres juegos independientes: **Pac-Man** (`game_pacman.c`), **Tetris** (`game_tetris.c`) y **Space Invaders** (`game_invaders.c`).
   * Al integrar la suite completa, el análisis de tamaño del binario enlazado (`riscv64-unknown-elf-size`) evidenció que la sección de código `.text` superaba los $16\text{ KiB}$ iniciales; en consecuencia, se escaló el parámetro `IMEM_WORDS` de $4096$ a $8192$ palabras ($32\text{ KiB}$, 16 bloques BSRAM) y se actualizó `link.ld`.

---

## Fase 5: Pruebas de Estabilidad e Integración Mecánica

1. **Depuración en Hardware y Estabilidad Eléctrica:**
   * Durante las pruebas prolongadas en prototipo, se evaluó la estabilidad de los rieles de alimentación ($5\text{ V}$, $3.3\text{ V}$ y $1.8\text{ V}$) y la integridad de las líneas de control del controlador ILI9486 (`RST`, `CS`, `WR`) frente a periodos de inactividad y manipulación física.
2. **Consolidación del Prototipo:**
   * Finalmente, se procedió al aseguramiento mecánico de los componentes (placa FPGA, módulo TFT y matriz de botones) y a la programación no volátil de la configuración en la memoria Flash interna de la Tang Nano 9K.