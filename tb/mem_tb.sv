// lsu + dmem (lectura sincrona) contra un modelo de memoria por bytes: miles de stores/loads aleatorios (sb/sh/sw, lb/lbu/lh/lhu/lw).
module mem_tb;
  logic clk = 0, mem_write = 0;
  logic [2:0] funct3 = 0;
  logic [31:0] addr = 0, wdata = 0, wdata_al, rdata_word, rdata;
  logic [3:0] we;
  int errors = 0, checks = 0;
  logic [7:0] model[0:63];

  initial forever #5 clk = ~clk;

  lsu u_lsu (
      .mem_write,
      .funct3,
      .addr_lo(addr[1:0]),
      .wdata,
      .wdata_al,
      .we,
      .rdata_word,
      .rdata
  );
  dmem #(
      .DEPTH(16)
  ) dm (
      .clk,
      .we,
      .a (addr),
      .wd(wdata_al),
      .rd(rdata_word)
  );

  task automatic do_store(input logic [2:0] f, input logic [31:0] a, d);
    funct3 = f;
    addr = a;
    wdata = d;
    mem_write = 1;
    @(posedge clk);
    #1;
    mem_write = 0;
    case (f[1:0])
      2'b00:   model[a] = d[7:0];
      2'b01: begin
        model[a&32'h3E] = d[7:0];
        model[(a&32'h3E)+1] = d[15:8];
      end
      default: for (int i = 0; i < 4; i++) model[(a&32'h3C)+i] = d[8*i+:8];
    endcase
  endtask

  task automatic do_load(input logic [2:0] f, input logic [31:0] a);
    logic [31:0] e;
    logic [ 7:0] bb;
    logic [15:0] hh;
    funct3 = f;
    addr = a;
    mem_write = 0;
    @(posedge clk);
    #1;  // lectura sincrona: el dato llega un ciclo despues
    bb = model[a];
    hh = {model[(a&32'h3E)+1], model[a&32'h3E]};
    case (f)
      3'b000: e = {{24{bb[7]}}, bb};
      3'b001: e = {{16{hh[15]}}, hh};
      3'b100: e = {24'd0, bb};
      3'b101: e = {16'd0, hh};
      default: e = {model[(a&32'h3C)+3], model[(a&32'h3C)+2], model[(a&32'h3C)+1], model[a&32'h3C]};
    endcase
    checks++;
    if (rdata !== e) begin
      errors++;
      $display("FAIL load f3=%b addr=%0d: %h (esperado %h)", f, a, rdata, e);
    end
  endtask

  logic [2:0] lf[0:4] = '{3'b000, 3'b001, 3'b010, 3'b100, 3'b101};
  initial begin
    for (int i = 0; i < 64; i++) model[i] = 8'd0;
    @(posedge clk);
    for (int k = 0; k < 4000; k++) begin
      logic [31:0] a;
      int sz;
      sz = $urandom_range(2, 0);
      if ($urandom_range(1, 0) == 0) begin  // store
        a = $urandom_range(63, 0);
        if (sz == 1) a = a & 32'h3E;
        if (sz == 2) a = a & 32'h3C;
        do_store(sz[2:0], a, $urandom);
      end else begin  // load
        int li;
        li = $urandom_range(4, 0);
        a  = $urandom_range(63, 0);
        if (lf[li] == 3'b001 || lf[li] == 3'b101) a = a & 32'h3E;
        if (lf[li] == 3'b010) a = a & 32'h3C;
        do_load(lf[li], a);
      end
    end
    if (errors == 0) $display("MEM: TODAS LAS PRUEBAS PASARON (%0d lecturas verificadas)", checks);
    else $display("MEM: %0d errores", errors);
    $finish;
  end
endmodule
