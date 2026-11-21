// Receptor UART 8N1. CLKS_PER_BIT = frecuencia del reloj / baudios. Muestrea a mitad de cada bit.
module uart_rx #(
    parameter int CLKS_PER_BIT = 59
) (
    input  logic       clk,
    input  logic       rx,     // asincrono: se sincroniza aqui dentro
    output logic       valid,  // 1 ciclo por cada byte recibido
    output logic [7:0] data
);
  localparam logic [15:0] FULL = 16'(CLKS_PER_BIT - 1);
  localparam logic [15:0] HALF = 16'(CLKS_PER_BIT / 2 - 1);

  logic r1 = 1'b1, r2 = 1'b1;
  always_ff @(posedge clk) begin
    r1 <= rx;
    r2 <= r1;
  end

  typedef enum logic [1:0] {
    S_IDLE,
    S_START,
    S_DATA,
    S_STOP
  } state_t;
  state_t        st = S_IDLE;
  logic   [15:0] cnt = '0;
  logic   [ 2:0] bit_i = '0;
  logic   [ 7:0] sh = '0;

  always_ff @(posedge clk) begin
    valid <= 1'b0;
    case (st)
      S_IDLE:
      if (!r2) begin
        st  <= S_START;
        cnt <= '0;
      end
      S_START:
      if (cnt == HALF) begin
        cnt <= '0;
        if (!r2) begin
          st <= S_DATA;
          bit_i <= '0;
        end else st <= S_IDLE;  // falso inicio
      end else cnt <= cnt + 16'd1;
      S_DATA:
      if (cnt == FULL) begin
        cnt <= '0;
        sh  <= {r2, sh[7:1]};  // el bit menos significativo llega primero
        if (bit_i == 3'd7) st <= S_STOP;
        else bit_i <= bit_i + 3'd1;
      end else cnt <= cnt + 16'd1;
      S_STOP:
      if (cnt == FULL) begin
        st <= S_IDLE;
        if (r2) begin
          valid <= 1'b1;
          data  <= sh;
        end  // sin bit de parada valido: se descarta
      end else cnt <= cnt + 16'd1;
      default: st <= S_IDLE;
    endcase
  end
endmodule
