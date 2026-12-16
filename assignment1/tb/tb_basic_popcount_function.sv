`timescale 1ns/1ps

module tb_basic_popcount_function;
  localparam int N  = 8;
  localparam int CW = $clog2(N+1);

  logic [N-1:0]  x;
  logic [CW-1:0] count;

  popcount_function #(.N(N)) dut (.x(x), .count(count));

  task automatic check(input logic [N-1:0] value);
    logic [CW-1:0] expected;
    begin
      x = value;
      #1;
      expected = CW'($countones(value));
      assert (count === expected)
        else $fatal(1, "x=%h: expected %0d got %0d", value, expected, count);
    end
  endtask

  initial begin
    $dumpfile(`FST_PATH); $dumpvars;

    check(8'h00);
    check(8'hFF);
    check(8'h01);
    check(8'h80);
    check(8'h0F);
    check(8'hAA);
    check(8'h55);
    check(8'h3C);

    $display("PASS");
    $finish;
  end
endmodule
