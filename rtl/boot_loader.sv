// Cargador de programas por UART. Escribe en la memoria de instrucciones y/o la de datos
// MIENTRAS el procesador esta detenido (cpu_hold = 1), asi no hay que resintetizar.
//
// Protocolo (PC -> FPGA), todo en bytes:
//   0xA5  destino  addr_lo addr_hi  n_lo n_hi   <n palabras de 4 bytes, little-endian>   checksum
//         destino: 0 = memoria de instrucciones, 1 = memoria de datos
//         addr = primera palabra; checksum = suma de los bytes de datos modulo 256
//         respuesta de la FPGA: 'K' si el checksum coincide, 'E' si no
//   0x5A  ejecutar: suelta el procesador (responde 'K')
// Las respuestas se encolan (hasta 4), asi que el PC puede enviar sin esperar cada acuse.
// El procesador se detiene al recibir 0xA5 y se suelta con 0x5A, con el boton de reset, o solo si pasan
// TIMEOUT ciclos sin recibir bytes (para no quedarse colgado si el PC se desconecta a mitad).
module boot_loader #(
    parameter int TIMEOUT = 3_375_000
) (
    input  logic        clk,
    reset,
    input  logic        rx_valid,
    input  logic [ 7:0] rx_data,
    output logic        tx_start,
    output logic [ 7:0] tx_data,
    input  logic        tx_busy,
    output logic        cpu_hold,
    output logic        imem_we,
    output logic [15:0] imem_waddr,
    output logic [31:0] imem_wdata,
    output logic        dmem_we,
    output logic [15:0] dmem_waddr,
    output logic [31:0] dmem_wdata
);
  typedef enum logic [2:0] {
    S_IDLE,
    S_TGT,
    S_AL,
    S_AH,
    S_NL,
    S_NH,
    S_DATA,
    S_SUM
  } state_t;
  state_t st = S_IDLE;
  logic   target = 1'b0;
  logic [15:0] waddr = '0, left = '0;
  logic [ 1:0] bidx = '0;
  logic [23:0] wbuf = '0;
  logic [ 7:0] sum = '0;
  logic [31:0] to_cnt = '0;
  logic        hold_q = 1'b0;
  logic resp_push = 1'b0, resp_val = 1'b0;  // pide una respuesta: 1 = 'K', 0 = 'E'
  logic [3:0] rq = '0;  // cola de respuestas pendientes (la mas antigua en rq[0])
  logic [2:0] rq_n = '0;

  assign cpu_hold = hold_q;

  always_ff @(posedge clk) begin
    resp_push <= 1'b0;
    imem_we   <= 1'b0;
    dmem_we   <= 1'b0;

    if (reset) begin
      st <= S_IDLE;
      hold_q <= 1'b0;
      to_cnt <= '0;
    end else begin
      if (rx_valid) begin
        case (st)
          S_IDLE: begin
            if (rx_data == 8'hA5) begin
              hold_q <= 1'b1;
              st <= S_TGT;
            end else if (rx_data == 8'h5A) begin
              hold_q <= 1'b0;
              resp_push <= 1'b1;
              resp_val <= 1'b1;
            end
          end
          S_TGT: begin
            target <= rx_data[0];
            st <= S_AL;
          end
          S_AL: begin
            waddr[7:0] <= rx_data;
            st <= S_AH;
          end
          S_AH: begin
            waddr[15:8] <= rx_data;
            st <= S_NL;
          end
          S_NL: begin
            left[7:0] <= rx_data;
            st <= S_NH;
          end
          S_NH: begin
            left <= {rx_data, left[7:0]};
            sum  <= 8'd0;
            bidx <= 2'd0;
            st   <= ({rx_data, left[7:0]} == 16'd0) ? S_SUM : S_DATA;
          end
          S_DATA: begin
            sum  <= sum + rx_data;
            bidx <= bidx + 2'd1;
            case (bidx)
              2'd0: wbuf[7:0] <= rx_data;
              2'd1: wbuf[15:8] <= rx_data;
              2'd2: wbuf[23:16] <= rx_data;
              default: begin  // cuarto byte: palabra completa
                if (target) begin
                  dmem_we <= 1'b1;
                  dmem_waddr <= waddr;
                  dmem_wdata <= {rx_data, wbuf};
                end else begin
                  imem_we <= 1'b1;
                  imem_waddr <= waddr;
                  imem_wdata <= {rx_data, wbuf};
                end
                waddr <= waddr + 16'd1;
                left  <= left - 16'd1;
                if (left == 16'd1) st <= S_SUM;
              end
            endcase
          end
          S_SUM: begin
            resp_val  <= (rx_data == sum);
            resp_push <= 1'b1;
            st        <= S_IDLE;
          end
          default: st <= S_IDLE;
        endcase
      end

      // tiempo de espera: solo cuenta mientras el procesador esta detenido
      if (!hold_q || rx_valid) to_cnt <= '0;
      else if (to_cnt == 32'(TIMEOUT)) begin
        hold_q <= 1'b0;
        st <= S_IDLE;
        to_cnt <= '0;
      end else to_cnt <= to_cnt + 32'd1;
    end
  end

  // Cola de respuestas: no se pierde ninguna aunque el PC envie sin esperar el acuse anterior.
  always_ff @(posedge clk) begin
    tx_start <= 1'b0;
    if (reset) rq_n <= 3'd0;
    else if (resp_push) begin
      if (rq_n < 3'd4) begin
        rq[rq_n[1:0]] <= resp_val;
        rq_n <= rq_n + 3'd1;
      end
    end else if (rq_n != 3'd0 && !tx_busy && !tx_start) begin
      tx_data  <= rq[0] ? "K" : "E";
      tx_start <= 1'b1;
      rq       <= {1'b0, rq[3:1]};
      rq_n     <= rq_n - 3'd1;
    end
  end
endmodule
