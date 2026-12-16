`timescale 1ns/1ps

module popcount_lut #(
  parameter int N = 9
  //make gds DESIGN=popcount_lut
) (
  input  logic [N-1:0]           x,
  output logic [$clog2(N+1)-1:0] count
);

  function automatic logic [$clog2(N+1)-1:0] popcount(input logic [N-1:0] v);
  popcount = '0;
    for(int i = 0; i < N; i++)begin
      popcount = v[i] + popcount;
    end
  endfunction

  //cells to fill, 2^n
  localparam cells = 1 <<< N;
  //create array of cells, each cell contains bits for worst cast max count of 1s
  logic [$clog2(N+1)-1:0] lookUpTable[cells];
  //not sure why this needed but i searched this up
  initial begin
      for(int i = 0; i < cells; i++) begin
    //i from 0 to 2^n-1, can be passed into popcount function w truncate/clamp shouldnt matter
     lookUpTable[i] = popcount(i);
    end
  end

  always_comb begin
    count = lookUpTable[x];
  end


endmodule
