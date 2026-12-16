# Assignment 3: Pipelined Dense Layers

In this assignment you build the datapath of a neural-network **dense (fully connected) layer** from the ground up.

But fear not!
You are given [a reference design taught in the lectures.](https://github.com/abarajithan11/digital-design/blob/main/material/rtl/systems/reduction_tree_min.sv)
You only need to understand and modify it, then utilize it to create wrappers around it.

Here is the exact operation expected by the `dense_qrelu` module.
Note that your RTL will look very different from this, since you are creating this behavior out of three nested modules, and one of them is a parametrized adder tree.
But understanding this mathematical operation will help you wrap your head around the big picture.
Mapping this behavior to hardware is a critical skill for a hardware designer:

```systemverilog
logic signed [N_IN-1:0]           [W_X  -1:0] x;    // input vector
logic signed [N_OUT-1:0][N_IN-1:0][W_K  -1:0] K;    // weights matrix
logic signed [N_OUT-1:0]          [W_B  -1:0] B;    // bias vector
logic signed [N_OUT-1:0]          [W_ACC-1:0] acc;  // accumulators  (Kx + B)
logic signed [N_OUT-1:0]          [W_X  -1:0] y;    // quantized outputs

always_comb
  for (int o = 0; o < N_OUT; o++) begin            // dense_qrelu: one neuron per output
    logic signed [N_IN-1:0][W_X+W_K-1:0] prod;
    acc[o] = 0;                                    
    for (int i = 0; i < N_IN; i++) begin           // vector multiply add
      prod[i] = K[o][i] * x[i];                    // elementwise products  K * x               
      acc[o] += prod[i];                           // reduction_tree_add sums the products
    end
    acc[o] += B[o]; // Adding the bias
    y  [o] = quant_relu(acc[o], SHIFT, RELU);       // quant_relu (Assignment 2)
  end
```

This is conceptual behavior, not the module implementation. The actual `K` and `B` parameters are flat vectors; Parts 2 and 3 explain how to create packed views for indexing.

Your job is to turn this into the pipelined, width-correct hardware across the three parts below.
See [Packed and Unpacked Arrays](https://abapages.com/digital-design/systemverilog.html#packed-and-unpacked-arrays) for array indexing and flattening rules used in this assignment.

Do not change the provided module names, ports, or parameter names/types, and do not hard-code the default sizes or constants. Hidden tests override them.

Deliverables:

1. `rtl/reduction_tree_add.sv` - pipelined binary adder tree, `y = sum(x)`.
2. `rtl/vector_mac.sv` - `y = sum(K[i] * x[i]) + B`.
3. `rtl/dense_qrelu.sv` - `N_OUT` MACs + `quant_relu`, computing `WX + B` then quantizing.
4. From the post-route `dense_qrelu` timing report: worst setup slack, worst hold slack, and maximum frequency. Submit these values to Gradescope through `a3-part1`.

Commit and push your work, then submit to Gradescope.
Your `rtl/*.sv` is checked by public and hidden tests; the timing values are submitted separately through `a3-part1`.

> **Pipelining & timing (applies to all three modules).**
> Every module is a feed-forward pipeline clocked by `clk`, reset by active-low `rstn`, and gated by a clock-enable `cen`.
> - Latency is `$clog2(N)` **enabled** clock cycles for Parts 1 and 2, and `$clog2(N_IN)` for Part 3: one pipeline register per tree stage.
> - When `cen=0`, **every** pipeline stage must hold its value (freeze).
> - On `!rstn`, every register clears to `0`.

---

## Part 1 - `reduction_tree_add`

**Module**: `reduction_tree_add`

- Parameters: `N, W_X, W_Y = W_X + $clog2(N), REG_INTERVAL = 1`
- Inputs: `input signed [N-1:0][W_X-1:0] x`
- Outputs: `output signed [W_Y-1:0] y`

**Spec**: 
- The summation: `y = x[0] + x[1] + ... + x[N-1]` (signed)
- Pipelined as a **binary reduction tree**.

Start from the reference minimum-tree and change the reduce operation from "pick the smaller" to "add": <https://github.com/abarajithan11/digital-design/blob/main/material/rtl/systems/reduction_tree_min.sv>

### How the tree is shaped

Set `N_PAD = 2**$clog2(N)`, the smallest power of two greater than or equal to `N`.
Copy the `N` inputs into the first `N` leaves and set the remaining leaves to signed zero.
Zero is the identity for addition, so padding does not change the sum, and synthesis removes the constant-zero logic.

Each stage now contains exactly half as many nodes as the previous stage.
`node j` of the next stage is always
`tree[stage][2j] + tree[stage][2j+1]`; no odd-node special case is needed.
This works for both power-of-two and non-power-of-two `N`.

```
          x0  x1    x2  x3    x4   0     0   0    tree[0][0..7] (N=5, N_PAD=8)
           \ /       \ /       \  /      \ /
stage 0:   add       add       add       add
             \       /           \       /
stage 1:       add                 add
                  \               /
stage 2:              add = y
```

`DEPTH = $clog2(N)` stages.
Index the pipeline as `tree[stage][node]`.

### Width handling (do this carefully)

Each addition can grow the result by one bit.
Adding at stage `s` needs about `W_X + s` bits, capped at `W_Y`.

- **Declare** the storage array at the **widest** width you will ever need (`W_Y`) and the padded node count: `logic signed [N_PAD-1:0][W_Y-1:0] tree [DEPTH:0];`
- Initialize `tree[0][i]` from `x[i]` when `i < N`; initialize padded leaves to `'0`.
- At **each** step, read the operands, **cast** them to that stage's width, add, and cast the result before storing.
  The `$clog2(N)`-th stage output is cast to `W_Y`.
- Everything is **signed**.
  Cast with `$signed(...)` and size-cast with `WIDTH'(...)` so the sign bit extends correctly.
  A width mistake shows up as a wrong sum only for large/negative inputs, so the `basic` test may pass while the hidden test fails.

Register every stage with an `always_ff` gated by `cen`, so the pipeline is `$clog2(N)` stages deep.

> The three modules carry a `REG_INTERVAL` parameter that controls how many stages share one pipeline register.
> Assignment 3 uses the default (`REG_INTERVAL=1`), which registers every stage.
> The implementation also supports larger intervals; Assignment 4 reuses this tree with `REG_INTERVAL=2`.

**Test**: `make sim DESIGN=reduction_tree_add`

---

## Part 2 - `vector_mac`

**Module**: `vector_mac`
- Parameters: `N, W_X, W_K, W_B, W_ACC = W_X+W_K+$clog2(N)+1, REG_INTERVAL = 1, K, B`
- Inputs: `input signed [N-1:0][W_X-1:0] x`, 
- Outputs: `output signed [W_ACC-1:0] y`.

**Spec**: 
- Elementwise multiply, and sum to produce a single value, then add to bias. 
- `y = sum (K[i] * x[i]) + B`.

`K` (`[N*W_K-1:0]`) and `B` (`[W_B-1:0]`) are flat packed **compile-time parameters**, not ports.
Inside the module, assign `K` to a packed multidimensional view such as `logic signed [N-1:0][W_K-1:0] weights` for clean indexing.
Because `K` is constant, each `K[i] * x[i]` synthesizes to a cheap constant-multiply, not a full multiplier.

Build it by **feeding the products into your Part-1 tree**:

1. Assign `weights = K`, then compute `terms[i] = $signed(weights[i]) * $signed(x[i])` - a signed product of width `W_PRODUCT = W_X + W_K`.
2. Instantiate `reduction_tree_add` with `W_X = W_PRODUCT` to get `sum = sum(terms)` (its output width is `W_SUM = W_PRODUCT + $clog2(N)`).
3. Add the bias combinationally: `y = W_ACC'($signed(sum)) + W_ACC'($signed(B))`.

Mind signedness and widths at every cast (`$signed`, then `W_ACC'(...)`), exactly as in Part 1.

**Test**: `make sim DESIGN=vector_mac`

---

## Part 3 - `dense_qrelu`

**Module**: `dense_qrelu`

- Parameters: `N_IN, N_OUT, W_X, W_K, W_B, W_ACC, SHIFT, REG_INTERVAL = 1, RELU, K, B`
- Inputs: `input signed [N_IN-1:0][W_X-1:0] x`
- Outputs: `output signed [N_OUT-1:0][W_X-1:0] y`

**Spec**: 
- a full dense layer `Y = quant_relu(K·X + B)`.
- `x` is one input vector of `N_IN` elements
- There are `N_OUT` output neurons.
For each output `o`:

```
y[o] = quant_relu( sum over i of K[o][i] * x[i]  +  B[o] )
```

The parameters are flat vectors: `K[N_OUT*N_IN*W_K-1:0]` and
`B[N_OUT*W_B-1:0]`. Assign them to packed multidimensional views
`weights[N_OUT-1:0][N_IN-1:0][W_K-1:0]` and
`biases[N_OUT-1:0][W_B-1:0]`, then index `weights[o]` and `biases[o]`.

Build it by **replicating Part 2 `N_OUT` times** and quantizing each result with Assignment 2's `quant_relu`:

1. `generate`/`for` over `o = 0 .. N_OUT-1`.
2. Instantiate one `vector_mac` per output, passing `weights[o]` and `biases[o]` as parameters - this gives the `W_ACC`-bit accumulator `weights[o]·x + biases[o]`.
3. Feed that accumulator into a `quant_relu #(.W_ACC(W_ACC), .W_Y(W_X), .SHIFT(SHIFT), .RELU(RELU))`; its output is `y[o]` (width `W_X`, same as the input elements, so layers can be chained).

`RELU` selects whether negative outputs are clamped to zero.
`quant_relu.sv` is not provided again. Copy your working Assignment 2 implementation into `rtl/`; the file list already references it.

**Test**: `make sim DESIGN=dense_qrelu`

---

## Module hierarchy

```
dense_qrelu                         WX + B, then quantize   (Part 3)
│   generate for o in 0 .. N_OUT-1:
|────── vector_mac   #(K = weights[o], B = biases[o])           (Part 2)
│       |── terms[i] = weights[o][i] * x[i]      constant multiply
│       └── reduction_tree_add                  sum(terms)      (Part 1)
└────── quant_relu   (from Assignment 2)        shift / round / clamp / ReLU
```

Build and test them **bottom-up**: get `reduction_tree_add` passing first, then `vector_mac`, then `dense_qrelu`.

---

## Getting Started

```bash
make start                             # start the Docker container
make enter                             # open a shell in the container

# compile + run the basic testbench for a design (pick one):
make sim DESIGN=reduction_tree_add
make sim DESIGN=vector_mac
make sim DESIGN=dense_qrelu
```

Each `basic` testbench runs ~5 cases and prints `PASS` on success; on a mismatch it `$fatal`s with the offending inputs, your `y`, and the expected value.

## Check post-route timing

After your simulations pass, build the `dense_qrelu` layout:

```bash
make gds DESIGN=dense_qrelu
```

The final timing report is:

```text
openroad/work/reports/asap7/dense_qrelu/base/6_finish.rpt
```

In that report, record:

- **Worst setup slack:** `finish report_worst_slack` (`worst slack max`). The full setup path is under `finish report_checks -path_delay max`.
- **Worst hold slack:** the smallest `slack` for a `Path Group: clk` path under `finish report_checks -path_delay min` (do not report an asynchronous reset removal check).
- **Maximum frequency:** `fmax` under `finish report_clock_min_period`.

A visualization of the worst setup path is written to:

```text
openroad/work/reports/asap7/dense_qrelu/base/final_worst_path.webp
```

Submit the three timing values, including their units, to Gradescope through `a3-part1`.

## Targets

| Target | Description |
|--------|-------------|
| `sim DESIGN=<name>` | Compile and run the basic testbench |
| `gds DESIGN=<name>` | Run the RTL-to-GDS flow |
| `show_layout DESIGN=<name>` | Open the GDS in KLayout |
| `show_3d DESIGN=<name>` | View the 3D chip model |

All design-specific build targets take a `DESIGN=<name>` argument.
