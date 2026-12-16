`timescale 1ns/1ps

module popcount_function #(
  parameter int N = 10
  //make gds DESIGN=popcount_function
) (
  input  logic [N-1:0]           x,
  output logic [$clog2(N+1)-1:0] count
);
  //$ meaning part of sv functions
  function automatic logic [$clog2(N+1)-1:0] popcount(input logic [N-1:0] v);
    //get number of bits that are 1 in the vector
      popcount = '0;
    for(int i = 0; i < N; i++)begin
      popcount = v[i] + popcount;
    end
  endfunction

  always_comb count = popcount(x);
endmodule
