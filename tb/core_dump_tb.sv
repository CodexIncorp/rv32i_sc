// Ejecuta un programa (+hex=archivo.hex) en el procesador y vuelca la traza de PCs y el estado final
// en el mismo formato que sw/rv32i_iss.py, para compararlos con diff (sw/difftest.py).
module core_dump_tb;
  logic clk = 0, reset = 1, mem_write;
  logic [31:0] pc, instr, write_data, data_addr, prev_pc;
  logic  [ 8:0] leds;
  logic  [31:0] rom         [0:1023];
  string        hexfile;
  int           steps = 0;
  bit           timeout = 0;

  riscv_soc dut (
      .clk,
      .reset,
      .pc,
      .instr,
      .sw_a (8'd0),
      .sw_b (8'd0),
      .sw_op(4'd0),
      .leds,
      .write_data,
      .data_addr,
      .mem_write
  );

  assign instr = rom[pc[11:2]];
  initial forever #5 clk = ~clk;

  initial begin
    for (int i = 0; i < 1024; i++) rom[i] = 32'h0000_0013;  // nop
    if (!$value$plusargs("hex=%s", hexfile)) begin
      $display("ERROR: falta +hex=<archivo.hex>");
      $finish;
    end
    $readmemh(hexfile, rom);

    repeat (2) @(negedge clk);
    reset   = 0;  // se suelta en un flanco de bajada
    prev_pc = pc;
    $display("P %08x", pc);
    forever begin
      @(negedge clk);
      if (pc === prev_pc) break;  // bucle final: instruccion que salta a si misma
      $display("P %08x", pc);
      prev_pc = pc;
      steps++;
      if (steps > 20000) begin
        timeout = 1;
        break;
      end
    end

    for (int r = 1; r < 32; r++) $display("R x%0d %08x", r, dut.core.dp.regs.rf[r]);
    for (int w = 0; w < 64; w++)
    $display(
        "M %0d %08x",
        w,
        {
          dut.dm.lane[3].mem[w], dut.dm.lane[2].mem[w], dut.dm.lane[1].mem[w], dut.dm.lane[0].mem[w]
        }
    );
    $display("L %03x", leds);
    if (timeout) $display("TIMEOUT");
    $finish;
  end
endmodule
