# Assignment 2

Deliverables:

1. `rtl/quant_relu.sv`
2. `rtl/popcount_function.sv`
3. `rtl/popcount_lut.sv`
4. Cell count from the place & route of `quant_relu.sv`
5. Plot of cell area from LUT vs Function implementation of `popcount`

(1,2,3) are to be submitted through the repository. Commit and push your work, then submit to **Assignment 2 (Part 2)** on Gradescope. You can do this by clicking on Github and selecting your repo from the dropdown. Only your `rtl/*.sv` is graded. Some tests are hidden and some are public. For the GDS, go to **Assignment 2 (Part 1)** on gradescope and submit under the appropriate boxes.

(4,5) are to be submitted through corresponding questions in **Assignment 2 - Part 1** in Gradescope.

---

## Part 1 — Quantized ReLU (`quant_relu`)

**Module**: `quant_relu #(W_ACC, W_Y, SHIFT, RELU)` —
`input signed [W_ACC-1:0] acc`, `output signed [W_Y-1:0] y`.

**Spec**: Shift the signed accumulator input right by `SHIFT` using banker's
rounding, clamp the result to the signed `W_Y` output range, and apply ReLU when
`RELU=1`.

- **banker's rounding / round-to-half-even**:
  - quotient = whole number, reminder = fraction
    - e.g. `3.7`: quotient = 3, reminder = 0.7
  - if reminder is more than half, round up
    - e.g. `3.7 -> 4`
  - if reminder is less than half round down
    - e.g. `3.2 -> 3`
  - if reminder is half, round to the nearest even number
    - e.g. `3.5 -> 4, 2.5 -> 2, 1.5 -> 2`
- **clamping**:
  - find the maximum and minimum representable by the output width, then saturate the output to those
- **relu (rectified linear unit)**:
  - relu(x) = if x > 0 then x else 0

**Deliverable**: run `make gds DESIGN=quant_relu` and report the number of cells. You can get number of cells from the field `finish__design__instance__count__stdcell` in `openroad/work/logs/asap7/{DESIGN}/base/6_report.json`.

---

## Part 2 — Popcount: function & LUT (`popcount_function`, `popcount_lut`)

Popcount (population count) is the number of set bits in an `N`-bit vector. Implement it two
ways, both with the same interface:

**Module**: `popcount_function #(N)` / `popcount_lut #(N)` —
`input [N-1:0] x`, `output [$clog2(N+1)-1:0] count`.

- `popcount_function` — compute the count with a SystemVerilog **function**
  (e.g. sum the bits in a loop).
- `popcount_lut` — compute the count with a **lookup table** indexed by `x`.

**Deliverable**: For `N` from **2,3,4...10**, run the GDS flow for each implementation and plot the **cell area** of `popcount_function` vs
`popcount_lut` as `N` grows. 
You can get the cell area (um^2) from the field `finish__design__instance__area__stdcell` in `openroad/work/logs/asap7/{DESIGN}/base/6_report.json`.
Upload to plot to the corresponding question in **Assignment 2 - Part 1** in Gradescope.

---

## Getting Started

```bash
make start                            # start the Docker container
make enter                            # open a shell in the container

# If the container gets into a bad state, stop it, refresh the image,
# and start a clean container:
make fresh
make enter

# compile + run the basic testbench for a design (pick one):
make sim DESIGN=quant_relu
make sim DESIGN=popcount_function
make sim DESIGN=popcount_lut

# RTL-to-GDS flow (for cell counts / area):
make gds DESIGN=quant_relu
make show_layout DESIGN=quant_relu    # view the GDS in KLayout (after make gds)
```

On macOS, connect a VNC client to `vnc://localhost:5902` for graphical tools.

All build targets take a `DESIGN=<name>` argument.

## Targets

| Target | Description |
|--------|-------------|
| `fresh` | Stop the existing container, refresh the Docker image, and start a clean container |
| `restart` | Stop and restart the container without refreshing the image |
| `kill` | Stop and remove the container |
| `sim DESIGN=<name>` | Compile and run the basic testbench |
| `gds DESIGN=<name>` | Run the RTL-to-GDS flow |
| `show_layout DESIGN=<name>` | Open the GDS in KLayout |
| `show_3d DESIGN=<name>` | View the 3D chip model |
