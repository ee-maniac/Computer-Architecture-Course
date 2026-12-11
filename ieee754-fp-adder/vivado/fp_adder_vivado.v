`timescale 1ns/1ns
module fp_adder(
//-----------------------Port directions and deceleration  
   input [31:0] a, 
   input [31:0] b, 
   output [31:0] s
    );
//------------------------------------------------------

assign s = a & b;

endmodule