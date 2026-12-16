module tb_basic_reduction_tree_add;

  timeunit 1ns/1ps;
  localparam int N = 5, W_X = 5, W_Y = 8, LATENCY = $clog2(N);

  logic clk = 0, rstn = 0, cen = 0;
  logic signed [N-1:0][W_X-1:0] x;
  logic signed              [W_Y-1:0] y;

  initial forever #1 clk = !clk;
  task automatic posedge_clk(int n = 1);
    repeat (n) @(posedge clk); #1ps;
  endtask

  reduction_tree_add #(.N(N), .W_X(W_X), .W_Y(W_Y)) dut (.*);

  // Drive x, hold it for LATENCY enabled cycles so the pipeline fills, then check y.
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

    check('{ 7, -2,  9, -4,  1},  11);  // mixed signs
    check('{ 0,  0,  0,  0,  0},   0);  // all zero
    check('{15, 15, 15, 15, 15},  75);  // max positive input
    check('{-16,-16,-16,-16,-16}, -80); // min negative input
    check('{10, -3, -8,  5, -1},   3);  // mixed

    $display("PASS");
    $finish;
  end
endmodule
