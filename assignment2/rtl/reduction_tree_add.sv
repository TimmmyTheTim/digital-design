module reduction_tree_add #(
  parameter int 
    N = 8, //no input elements
    W_X = 8, //bit width of input
    W_Y = W_X + $clog2(N),  //max output we will ever need
    REG_INTERVAL = 1,
  localparam int DEPTH = $clog2(N) //no of stages required, 8 -> 4 -> 2 -> 1 = 3 depth
) (
  input  logic clk, rstn, cen,  //clock stuff
  input  logic signed [N-1:0][W_X-1:0] x, //input array of n elements of width wx
  output logic signed [W_Y-1:0] y //one output of width wy
);

  localparam int N_PAD = 2**DEPTH;  //number of leaves we need
  //localparam logic [W_X-1:0] MAX = (W_X'(1) << (W_X-1)) - 1'b1; //gets the maximum value possible of width wx

  genvar stage, node; //generate loop variables
  //logic [DEPTH:0][N_PAD-1:0][W_X-1:0] tree; //stage we are in, num leaves initial, data in leaf
  logic signed [N_PAD-1:0][W_Y-1:0] tree [DEPTH:0];
  //different declaration because only the "packed" data is signed but depth:0 is unsigned

  //fill the first stage with x[i] then MIN
  always_comb begin
    for (int i = 0; i < N_PAD; i++)
      tree[0][i] = i < N ? W_Y'(x[i]) : '0; //was MAX
  end

  for (stage = 0; stage < DEPTH; stage++) begin : g_stage //generate loop for stage
    localparam int NUM_NODES = N_PAD >> (stage + 1);  
    localparam int STAGEWIDTH = W_X + stage;
    //each stage needs half as many nodes so, 1000 becomes 0100 8 becomes 4, num nodes for the next stage
    for (node = 0; node < NUM_NODES; node++) begin : g_node //generate loop for nodes
      logic signed [W_Y-1:0] left, right; //create two variables for left and right leaf values, needs to be W_Y
      //nodes are signed
      always_comb begin //initialize left and right to current stage nodes, width W_Y
        left  = tree[stage][2*node];
        right = tree[stage][2*node+1];
      end

      //We read the nodes, now we need to cast to proper width

      //when pos edge, or reset
      always_ff @(posedge clk or negedge rstn)
      //is rstn drops down to 0, then reset next stage to 0s
        if (!rstn)     tree[stage+1][node] <= '0;
        //if enabled, then we do signed comparison, and select minimum value
        else if (cen)  tree[stage+1][node] <=
        (W_Y)'((STAGEWIDTH + 1)'(STAGEWIDTH'($signed(left)) + STAGEWIDTH'($signed(right))));
        //Okay so we first ensure left and right are signed, then we truncate to the stage width from W_Y
        //Then the result is stagewidth+1 bits, then we sign extend to W_Y to add to tree
    end
  end
  //output the bottom of the tree, which is at last stage, and first element.
  always_comb y = tree[DEPTH][0];
endmodule
