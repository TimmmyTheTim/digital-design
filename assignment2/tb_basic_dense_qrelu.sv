module tb_basic_dense_qrelu;

  timeunit 1ns/1ps;
  localparam int N_IN = 4, N_OUT = 2, W_X = 4, W_K = 4;
  localparam int W_B = 8, W_ACC = 16, SHIFT = 1, LATENCY = $clog2(N_IN);

  // K[o][i]: output 1 = {3,1,1,-2}, output 0 = {0,-1,2,1}

  localparam logic signed [N_OUT-1:0][N_IN-1:0][W_K-1:0] K = {
    4'sd3, 4'sd1, 4'sd1, -4'sd2,
    4'sd0, -4'sd1, 4'sd2, 4'sd1
  };
  localparam logic signed [N_OUT-1:0][W_B-1:0] B = {-8'sd4, 8'sd2};

  logic clk = 0, rstn = 0, cen = 0;
  logic signed [N_IN-1:0][W_X-1:0] x;
  logic signed [N_OUT-1:0][W_X-1:0] y;

  initial forever #1 clk = !clk;
  task automatic posedge_clk(int n = 1);
    repeat (n) @(posedge clk); #1ps;
  endtask

  dense_qrelu #(
    .N_IN(N_IN), 
    .N_OUT(N_OUT), 
    .W_X(W_X), 
    .W_K(W_K),
    .W_B(W_B), 
    .W_ACC(W_ACC), 
    .SHIFT(SHIFT), 
    .RELU(1), 
    .K(K), 
    .B(B)
  ) dut (.*);

  // y[o] = quant_relu( sum(K[o][i]*x[i]) + B[o] ).  exp0 -> y[0], exp1 -> y[1].
  task automatic check(input logic signed [N_IN-1:0][W_X-1:0] xin,
                       input int exp0, input int exp1);
    x   = xin;
    cen = 1;
    posedge_clk(LATENCY);
    assert (int'($signed(y[0])) == exp0 && int'($signed(y[1])) == exp1)
      else $fatal(1, "x=%p  y={%0d,%0d}  expected={%0d,%0d}",
                  xin, $signed(y[1]), $signed(y[0]), exp1, exp0);
  endtask

  initial begin
    $dumpfile(`FST_PATH); $dumpvars;
    x = '0;
    posedge_clk(2);
    rstn = 1;

    check('{-1, 1, 2, 3}, 4, 0);  // y1 negative -> ReLU zeroes it
    check('{ 0, 0, 0, 0}, 1, 0);  // bias only
    check('{ 2, 2, 2, 2}, 3, 1);
    check('{ 3, 3, 3, 3}, 4, 2);  // y1 acc=5, >>1 rounds 2.5 -> 2 (half-even)
    check('{ 7, 7, 7,-8}, 0, 7);  // y1 saturates to max (+7)

    $display("PASS");
    $finish;
  end
endmodule
