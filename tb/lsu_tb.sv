module lsu_tb;
  logic       mem_write = 0;
  logic [2:0] funct3 = 0;
  logic [1:0] addr_lo = 0;
  logic [31:0] wdata = 0, wdata_al, rdata_word = 0, rdata;
  logic [3:0] we;
  int         errors = 0;

  lsu dut (.*);

  task automatic exp_store(input string n, input logic [2:0] f, input logic [1:0] lo,
                           input logic [31:0] wd, input logic [3:0] e_we, input logic [31:0] e_wd);
    mem_write = 1;
    funct3 = f;
    addr_lo = lo;
    wdata = wd;
    #1;
    if (we !== e_we || (e_we != 0 && wdata_al !== e_wd)) begin
      errors++;
      $display("FAIL store %s: we=%b wdata_al=%h (esperado %b %h)", n, we, wdata_al, e_we, e_wd);
    end
  endtask
  task automatic exp_load(input string n, input logic [2:0] f, input logic [1:0] lo,
                          input logic [31:0] e);
    mem_write = 0;
    funct3 = f;
    addr_lo = lo;
    rdata_word = 32'h8091A2B3;
    #1;
    if (rdata !== e) begin
      errors++;
      $display("FAIL load %s lo=%0d: %h (esperado %h)", n, lo, rdata, e);
    end
  endtask

  initial begin
    // stores
    exp_store("sb 0", 3'b000, 2'd0, 32'h000000AB, 4'b0001, 32'hABABABAB);
    exp_store("sb 1", 3'b000, 2'd1, 32'h000000AB, 4'b0010, 32'hABABABAB);
    exp_store("sb 2", 3'b000, 2'd2, 32'h000000AB, 4'b0100, 32'hABABABAB);
    exp_store("sb 3", 3'b000, 2'd3, 32'h000000AB, 4'b1000, 32'hABABABAB);
    exp_store("sh 0", 3'b001, 2'd0, 32'h0000ABCD, 4'b0011, 32'hABCDABCD);
    exp_store("sh 2", 3'b001, 2'd2, 32'h0000ABCD, 4'b1100, 32'hABCDABCD);
    exp_store("sw", 3'b010, 2'd0, 32'h12345678, 4'b1111, 32'h12345678);
    mem_write = 0;
    #1;
    if (we !== 4'b0000) begin
      errors++;
      $display("FAIL: sin mem_write no debe haber we");
    end

    // loads sobre la palabra 8091A2B3  (bytes: B3 A2 91 80)
    exp_load("lb", 3'b000, 2'd0, 32'hFFFFFFB3);
    exp_load("lb", 3'b000, 2'd1, 32'hFFFFFFA2);
    exp_load("lb", 3'b000, 2'd2, 32'hFFFFFF91);
    exp_load("lb", 3'b000, 2'd3, 32'hFFFFFF80);
    exp_load("lbu", 3'b100, 2'd0, 32'h000000B3);
    exp_load("lbu", 3'b100, 2'd3, 32'h00000080);
    exp_load("lh", 3'b001, 2'd0, 32'hFFFFA2B3);
    exp_load("lh", 3'b001, 2'd2, 32'hFFFF8091);
    exp_load("lhu", 3'b101, 2'd0, 32'h0000A2B3);
    exp_load("lhu", 3'b101, 2'd2, 32'h00008091);
    exp_load("lw", 3'b010, 2'd0, 32'h8091A2B3);

    if (errors == 0) $display("LSU: TODAS LAS PRUEBAS PASARON");
    else $display("LSU: %0d errores", errors);
    $finish;
  end
endmodule
