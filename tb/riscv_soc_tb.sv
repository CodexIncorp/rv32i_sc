// Prueba del procesador completo con riscvtest.hex (libro, sec. 7.6.3):
// exito si se escribe 25 en la direccion 100. Opcion: ./Vriscv_soc_tb +trace
module riscv_soc_tb;
  logic clk = 0, reset = 1;
  logic [31:0] write_data, data_addr, pc, imem_addr, instr;
  logic [8:0] leds;
  logic       mem_write;
  bit         finished = 0;

  riscv_soc dut (
      .clk,
      .reset,
      .pc,
      .imem_addr,
      .instr,
      .sw_a(8'd0),
      .sw_b(8'd0),
      .sw_op(4'd0),
      .leds,
      .ld_dmem_we(1'b0),
      .ld_dmem_waddr(16'd0),
      .ld_dmem_wdata(32'd0),
      .write_data,
      .data_addr,
      .mem_write
  );
  imem_sync #(
      .WORDS(64),
      .INIT_FILE("sw/riscvtest.hex")
  ) im (
      .clk,
      .addr (imem_addr),
      .rdata(instr)
  );

  initial forever #5 clk = ~clk;
  initial begin
    #22 reset = 0;
  end

  // Traza opcional: PC e instruccion en cada flanco de subida
  initial
    if ($test$plusargs("trace"))
      forever @(posedge clk) if (!reset) $display("t=%0t  pc=%h  instr=%h", $time, pc, instr);

  // Vigila las escrituras en memoria (en el flanco de bajada, valores ya estables)
  initial
    forever begin
      @(negedge clk);
      if (mem_write && !finished) begin
        if (data_addr === 32'd100 && write_data === 32'd25) begin
          $display("SIMULACION EXITOSA: se escribio 25 en la direccion 100");
          finished = 1;
          $finish;
        end else if (data_addr !== 32'd96) begin
          $display("FALLO: escritura inesperada addr=%0d dato=%0d", data_addr, write_data);
          finished = 1;
          $finish;
        end
      end
    end

  initial begin
    #10000;
    if (!finished) $display("FALLO: tiempo agotado, nunca se escribio 25 en 100");
    $finish;
  end
endmodule
