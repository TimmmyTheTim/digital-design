module vector_mac #(
  parameter int
    N            = 8, //no terms
    W_X          = 4, //width inputs
    W_K          = 4, //width vector
    W_B          = 8, //width bias
    W_ACC        = W_X + W_K + $clog2(N) + 1, // width accum
    REG_INTERVAL = 1,
  parameter logic signed [N*W_K-1:0] K = 32'h2d97a6e3,
  parameter logic signed   [W_B-1:0] B = 8'h3b
  )(
  input  logic clk, rstn, cen,
  input  logic signed [N-1:0][W_X-1:0] x,
  output logic signed          [W_ACC-1:0] y
  );

  //Steps to do
  //assign flat vector K to multi dimen packed vector weights
  //compute signed product with new width, assign to terms
  //instantiate reduction tree add, wx = wproduct, to sum terms, wsum = wproduct + $clog2(N)  
  logic signed [N-1:0][W_K-1:0] weights = K;
  localparam int W_PRODUCT = W_X+W_K;
  logic signed [N-1:0][W_PRODUCT-1:0] terms;
  always_comb begin
    for (int i = 0; i < N; i++)
      terms[i] = W_PRODUCT'($signed(weights[i]) * $signed(x[i]));
  end

  localparam int W_SUM = W_PRODUCT + $clog2(N);
  logic signed [W_SUM-1:0] sum;
  reduction_tree_add #(
    //params
    .N (N),
    .W_X (W_PRODUCT),
    .W_Y (W_SUM)
  ) sum_terms (
    //connect ports
    .clk (clk),
    .rstn (rstn),
    .cen (cen),
    .x (terms),
    .y (sum)
  );
  always_comb begin
    y = W_ACC'($signed(sum)) + W_ACC'($signed(B));
  end

 
endmodule
