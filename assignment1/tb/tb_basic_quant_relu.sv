`timescale 1ns/1ps

module tb_basic_quant_relu;
  localparam int W_ACC = 12;
  localparam int W_Y   = 8;
  localparam int SHIFT = 3;

  logic signed [W_ACC-1:0] acc;
  logic signed [W_Y-1:0]   y_relu, y_signed;

  quant_relu #(.W_ACC(W_ACC), .W_Y(W_Y), .SHIFT(SHIFT), .RELU(1'b1)) dut_relu (
    .acc(acc),
    .y(y_relu)
  );

  quant_relu #(.W_ACC(W_ACC), .W_Y(W_Y), .SHIFT(SHIFT), .RELU(1'b0)) dut_signed (
    .acc(acc),
    .y(y_signed)
  );

  task automatic check(input logic signed [W_ACC-1:0] value,
    input logic signed [W_Y-1:0] expected_relu,
    input logic signed [W_Y-1:0] expected_signed);
    begin
      acc = value;
      #1;
      assert (y_relu === expected_relu)
        else $fatal(1, "RELU=1 acc=%0d: expected %0d got %0d",
                    value, expected_relu, y_relu);
      assert (y_signed === expected_signed)
        else $fatal(1, "RELU=0 acc=%0d: expected %0d got %0d",
                    value, expected_signed, y_signed);
    end
  endtask

  initial begin
    $dumpfile(`FST_PATH); $dumpvars;

    check(12'sd0,     8'sd0,   8'sd0);
    check(12'sd7,     8'sd1,   8'sd1);
    check(12'sd20,    8'sd2,   8'sd2);
    check(-12'sd5,    8'sd0,  -8'sd1);
    check(12'sd2047,  8'sd127, 8'sd127);

    $display("PASS");
    $finish;
  end
endmodule
