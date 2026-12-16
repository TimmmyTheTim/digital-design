module dense_qrelu #(
  parameter int 
    N_IN         = 2,
    N_OUT        = 2,
    W_X          = 4,
    W_K          = 4,
    W_B          = 8,
    W_ACC        = 20,
    SHIFT        = 4,
    REG_INTERVAL = 1,
    RELU         = 1'b1,
  parameter logic signed [N_OUT*N_IN*W_K-1:0] K = 16'h2d97,
  parameter logic signed      [N_OUT*W_B-1:0] B = 16'h03fb
  )(
  input  logic clk, rstn, cen,
  input  logic signed [N_IN-1:0][W_X-1:0] x,
  output logic signed [N_OUT-1:0][W_X-1:0] y
  );

  logic signed [N_OUT-1:0][W_X-1:0] outputs;
  //generate loop
  genvar o;
  for (o = 0; o < N_OUT; o++) begin  : g_neuron //name generate block 

    localparam logic signed [N_IN*W_K-1:0] K_O = K[o*N_IN*W_K +: N_IN*W_K];
    //get weights for neuron o, a vector
    localparam logic signed [W_B-1:0] B_O = B[o*W_B +: W_B];
    //get bias for neuron 0
    logic signed [W_ACC-1:0] acc;
    //hold dot product

    vector_mac #(
        .N             (N_IN),
        .W_X           (W_X),
        .W_K           (W_K),
        .W_B           (W_B),
        .W_ACC         (W_ACC),
        .REG_INTERVAL  (REG_INTERVAL),
        .K             (K_O),
        .B             (B_O)
    ) mac (
        .*,
        .x (x),
        .y (acc)
    );

    //now we instantiate a quant relu 
      quant_relu #(
        .W_ACC (W_ACC), //pass the width of input
        .W_Y (W_X), //clamp
        .SHIFT (SHIFT), //quantization
        .RELU (RELU) 
      ) quantreluify (
        .acc (acc),  //pass the dot product of neuron from vector mac
        .y (outputs[o]) //output to outputs vector to be set to y later
      );
  end
  always_comb begin
    y = outputs;
  end
endmodule
