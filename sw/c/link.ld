/* Script de enlace: arquitectura Harvard (instrucciones y datos en memorias SEPARADAS, ambas desde 0).
 *   IMEM: el codigo (.text); el procesador arranca en 0, donde esta _start.
 *   DMEM: constantes (.rodata), variables inicializadas (.data), .bss, y la pila (al final, crece hacia abajo).
 * Las direcciones de carga (LMA) de .rodata y .data se ponen en una region ficticia para que no se
 * solapen con .text; el cargador copia esa imagen a la RAM de datos desde la direccion 0.
 * Cambia los tamanos si cambias IMEM_WORDS / RAM_WORDS en el hardware. */
ENTRY(_start)
MEMORY
{
    IMEM  (rx) : ORIGIN = 0x00000000, LENGTH = 32K
    DMEM  (rw) : ORIGIN = 0x00000000, LENGTH = 8K
    DLOAD (r)  : ORIGIN = 0x20000000, LENGTH = 8K
}
SECTIONS
{
    .text   : { *(.text.start) *(.text .text.*) }                         > IMEM
    .rodata : { *(.rodata .rodata.*) *(.srodata .srodata.*) . = ALIGN(4); } > DMEM AT> DLOAD
    .data   : { *(.data .data.*) *(.sdata .sdata.*) . = ALIGN(4); }         > DMEM AT> DLOAD
    .bss (NOLOAD) : { __bss_start = .; *(.bss .bss.*) *(.sbss .sbss.*) *(COMMON) . = ALIGN(4); __bss_end = .; } > DMEM
    _stack_top = ORIGIN(DMEM) + LENGTH(DMEM);
    /DISCARD/ : { *(.comment) *(.eh_frame*) }
}
