// Ejecuta un programa (+hex=archivo.hex) en el procesador y vuelca la traza de PCs y el estado final
// en el mismo formato que sw/rv32i_iss.py, para compararlos con diff (sw/difftest.py).
// La memoria de instrucciones se modela aqui (sincrona). Los ciclos de espera de los loads (stall)
// no cuentan como instruccion: la traza registra una vez cada instruccion que se completa.
module core_dump_tb;
    logic        clk = 0, reset = 1, mem_write;
    logic [31:0] pc, imem_addr, instr, write_data, data_addr, prev_pc;
    logic [8:0]  leds;
    logic [31:0] rom [0:4095];
    logic [31:0] drom [0:2047];
    string       hexfile, dfile;
    int          dn = 0;
    int          cycles = 0;
    bit          done = 0, have_prev = 0, timeout = 0;

    riscv_soc #(.RAM_WORDS(2048)) dut (.clk, .reset, .pc, .imem_addr, .instr, .sw_a(8'd0), .sw_b(8'd0), .sw_op(4'd0), .leds,
                   .ld_dmem_we(1'b0), .ld_dmem_waddr(16'd0), .ld_dmem_wdata(32'd0),
                   .write_data, .data_addr, .mem_write);

    always_ff @(posedge clk) instr <= rom[imem_addr[13:2]];
    initial forever #5 clk = ~clk;

    // Estado inicial de la RAM de datos: basura (+junk) y/o una imagen (+dhex=archivo +dn=palabras).
    // Se hace en t = 1 para ir DESPUES de los bloques initial de dmem.sv, que la ponen a cero.
    initial begin
        #1;
        if ($test$plusargs("junk"))
            for (int w = 0; w < 2048; w++) begin
                dut.dm.lane[0].mem[w] = 8'hEF; dut.dm.lane[1].mem[w] = 8'hBE;
                dut.dm.lane[2].mem[w] = 8'hAD; dut.dm.lane[3].mem[w] = 8'hDE;
            end
        if ($value$plusargs("dhex=%s", dfile) && $value$plusargs("dn=%d", dn)) begin
            for (int w = 0; w < 2048; w++) drom[w] = 32'd0;
            $readmemh(dfile, drom);
            for (int w = 0; w < dn; w++) begin
                dut.dm.lane[0].mem[w] = drom[w][7:0];   dut.dm.lane[1].mem[w] = drom[w][15:8];
                dut.dm.lane[2].mem[w] = drom[w][23:16]; dut.dm.lane[3].mem[w] = drom[w][31:24];
            end
        end
    end

    task automatic sample();
        if (!dut.core.stall) begin
            if (have_prev && pc === prev_pc) done = 1;      // bucle final: instruccion que salta a si misma
            else begin
                $display("P %08x", pc);
                prev_pc = pc; have_prev = 1;
            end
        end
    endtask

    initial begin
        for (int i = 0; i < 4096; i++) rom[i] = 32'h0000_0013;      // nop
        if (!$value$plusargs("hex=%s", hexfile)) begin
            $display("ERROR: falta +hex=<archivo.hex>");
            $finish;
        end
        $readmemh(hexfile, rom);

        repeat (2) @(negedge clk);
        reset = 0;                                   // se suelta en un flanco de bajada
        sample();
        while (!done) begin
            @(negedge clk);
            sample();
            cycles++;
            if (cycles > 1000000) begin timeout = 1; break; end
        end

        for (int r = 1; r < 32; r++) $display("R x%0d %08x", r, dut.core.dp.regs.rf[r]);
        for (int w = 0; w < 2048; w++)
            if ({dut.dm.lane[3].mem[w], dut.dm.lane[2].mem[w], dut.dm.lane[1].mem[w], dut.dm.lane[0].mem[w]} != 32'd0)
                $display("M %0d %08x", w, {dut.dm.lane[3].mem[w], dut.dm.lane[2].mem[w],
                                           dut.dm.lane[1].mem[w], dut.dm.lane[0].mem[w]});
        $display("L %03x", leds);
        if (timeout) $display("TIMEOUT");
        $finish;
    end
endmodule
