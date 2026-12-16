`timescale 1ns/1ps

module quant_relu #(
  parameter int W_ACC = 16,
  parameter int W_Y   = 8,
  parameter int SHIFT = 4,
  parameter bit RELU  = 1'b1
) (
  input  logic signed [W_ACC-1:0] acc, //16 bit width
  output logic signed [W_Y-1:0]   y //8 bit output
);
    logic signed [W_ACC-1:0] quotient;
    logic signed [W_ACC-1:0] remainder;
    logic signed [W_ACC-1:0] preClampY;
    logic signed [W_ACC-1:0] half;

  always_comb begin
    if(SHIFT != 0)begin
      quotient = acc >>> SHIFT;
      remainder = acc - (quotient <<< SHIFT);
      half = ('d1 <<< (SHIFT-'d1));
      //shift right to divide
      //don't need to loop just take value of fraction and check if 0.5
      //don't care about fixed point
      //half of the divisor is 2^(shift-1)
      if(remainder > half) begin
        preClampY = quotient + 'd1;
      end else begin
        //odd bit
        if(remainder == half && quotient[0] == 'd1) begin
          preClampY = quotient + 'd1;
        end else begin
          preClampY = quotient;
        end
      end
    end
    //use shift to do 2^8 essentially
    if(preClampY > ((1 <<< (W_Y-1))-1))begin
      y = (1 <<< W_Y-1)-1;
    end else if (preClampY < -(1 <<< (W_Y-1))) begin
      y = -(1 <<< (W_Y-1));
    end else begin
      y = preClampY;
    end
    //relu param check. 
    if(RELU) begin
      if(acc < 0) begin
        y = '0;      
      end
    end

  end

endmodule
