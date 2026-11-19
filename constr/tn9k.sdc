// Reloj de 27 MHz de la Tang Nano 9K
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]

// Reloj derivado de la CPU: el top lo toma de free_cnt[CLK_DIV_LOG2-1].
// Con CLK_DIV_LOG2 = 2  ->  27 MHz / 4 = 6.75 MHz  (-divide_by 4).
// Si cambias CLK_DIV_LOG2 en top_tn9k.sv, cambia aqui el indice y el divisor
// (N = 1 -> free_cnt[0], /2 ; N = 3 -> free_cnt[2], /8 ; ...).
create_generated_clock -name cpu_clk -source [get_ports {clk}] -master_clock clk -divide_by 4 [get_nets {free_cnt[1]}]
