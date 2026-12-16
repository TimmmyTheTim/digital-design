module tb_basic_vector_mac;

  timeunit 1ns/1ps;
  localparam int N = 5, W_X = 4, W_K = 4, W_B = 8, W_ACC = 16;
  localparam int LATENCY = $clog2(N);
  // K[4..0] = {-2, 0, 3, -1, 2}
  localparam logic signed [N-1:0][W_K-1:0] K =
    {-4'sd2, 4'sd0, 4'sd3, -4'sd1, 4'sd2};
  localparam logic signed [W_B-1:0] B = 5;

  logic clk = 0, rstn = 0, cen = 0;
  logic signed [N-1:0][W_X-1:0] x;
  logic signed          [W_ACC-1:0] y;

  initial forever #1 clk = !clk;
  task automatic posedge_clk(int n = 1);
    repeat (n) @(posedge clk); #1ps;
  endtask

  vector_mac #(
    .N(N), .W_X(W_X), .W_K(W_K), .W_B(W_B), .W_ACC(W_ACC), .K(K), .B(B)
  ) dut (.*);

  // y = sum(K[i]*x[i]) + B.  Hold x for LATENCY enabled cycles, then check.
  task automatic check(input logic signed [N-1:0][W_X-1:0] xin, input int expected);
    x   = xin;
    cen = 1;
    posedge_clk(LATENCY);
    assert (int'(y) == expected)
      else $fatal(1, "x=%p  y=%0d  expected=%0d", xin, int'(y), expected);
  endtask

  initial begin
    $dumpfile(`FST_PATH); $dumpvars;
    x = '0;
    posedge_clk(2);
    rstn = 1;

    check('{ 5,  4,  3,  2,  1},   4);  // -1 + B
    check('{ 0,  0,  0,  0,  0},   5);  // bias only
    check('{ 7,  7,  7,  7,  7},  19);  // max positive input
    check('{-8, -8, -8, -8, -8}, -11);  // min negative input
    check('{ 1, -1,  2, -2,  3},  17);  // mixed signs

    $display("PASS");
    $finish;
  end
endmodule
