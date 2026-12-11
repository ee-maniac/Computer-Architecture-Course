`timescale 1ns/1ns
module fp_adder(
    input [31:0] a,
    input [31:0] b,
    output [31:0] s
    );

//------------------Seperation of mantissa and exponent
wire [25:0] fracs [1:0];
wire [7:0] exponents [1:0];
wire [1:0] implicit_bits;
wire signs [1:0];

assign implicit_bits[0] = ~(a[30:23] == 0);
assign implicit_bits[1] = ~(b[30:23] == 0);
assign exponents[0] = {a[30:23] & {8{implicit_bits[0]}}} + {7'b0, ~implicit_bits[0]};
assign exponents[1] = {b[30:23] & {8{implicit_bits[1]}}} + {7'b0, ~implicit_bits[1]};
assign fracs[0] = {implicit_bits[0], a[22:0], 2'b0};
assign fracs[1] = {implicit_bits[1], b[22:0], 2'b0};
assign signs[0] = a[31];
assign signs[1] = b[31];
//-------------------------------------------------------

//------------------Swapping of mantissa
wire [7:0] exp_diff;
wire [25:0] sw_fracs [1:0];
wire [7:0] sw_exponents [1:0];
wire sw_signs [1:0];
wire borrow;

assign {borrow, exp_diff} = {1'b0, exponents[0]} - {1'b0, exponents[1]};
assign sw_fracs[0] = fracs[borrow];
assign sw_fracs[1] = fracs[~borrow];
assign sw_exponents[0] = exponents[borrow];
assign sw_exponents[1] = exponents[~borrow];
assign sw_signs[0] = signs[borrow];
assign sw_signs[1] = signs[~borrow];
//--------------------------------------

//------------------Shifting of mantissa
wire sticky_bit;
wire [7:0] abs_exp_dif;
wire [26:0] final_fracs [1:0];
wire [7:0] sham [1:0];


assign abs_exp_dif = sw_exponents[0] - sw_exponents[1];
assign sham[0] = 8'd26 - abs_exp_dif;
assign sham[1] = 8'b0;
assign sticky_bit = | {sw_fracs[1] << sham[8'd26 < abs_exp_dif]};
assign final_fracs[0] = {sw_fracs[0], 1'b0};
assign final_fracs[1] = {fracs[~borrow] >> abs_exp_dif, sticky_bit};
//--------------------------------------

//------------------addition of mantissa
wire [27:0] addermux [1:0];
wire [27:0] adder_output;
wire [27:0] sign_adder_output;
wire cout;

assign addermux[0] = {{1'b0, final_fracs[0]} ^ {28{sw_signs[0]}}} + {27'b0, sw_signs[0]};
assign addermux[1] = {{1'b0, final_fracs[1]} ^ {28{sw_signs[1]}}} + {27'b0, sw_signs[1]};
assign {cout, adder_output} = $signed(addermux[0]) + $signed(addermux[1]);
assign sign_adder_output = {adder_output ^ {28{cout}}} + {27'b0, cout};
//--------------------------------------

//------------------shifting of addition
wire [27:0] norm_adder_output;
wire [27:0] final_mantissa;
wire [27:0] final_rounded_mantissa;
wire [27:0] ultra_final_rounded_mantissa;
wire [7:0] final_exponent;
wire [7:0] ultra_final_exponent;
wire [5:0] lead_one_pos;
wire [7:0] mantissa_sham [1:0];
wire [7:0] pre_final_exponent;
wire round [2:0];
wire final_round;
wire index;

// assign round = (sign_adder_output[2:0] > 3'b100) | ((sign_adder_output[2:0] == 3'b100) & sign_adder_output[3]);
assign round[0] = (sign_adder_output[1:0] > 2'b10) | ((sign_adder_output[1:0] == 2'b10) & sign_adder_output[2]);
assign round[1] = (sign_adder_output[2:0] > 3'b100) | ((sign_adder_output[2:0] == 3'b100) & sign_adder_output[3]);
assign round[2] = (sign_adder_output[3:0] > 4'b1000) | ((sign_adder_output[3:0] == 4'b1000) & sign_adder_output[4]);

assign norm_adder_output = sign_adder_output >> 1'b1;
assign pre_final_exponent = sw_exponents[0] + 1'b1;
assign lead_one_pos = norm_adder_output[26] ? 26 :
                      norm_adder_output[25] ? 25 :
                      norm_adder_output[24] ? 24 :
                      norm_adder_output[23] ? 23 :
                      norm_adder_output[22] ? 22 :
                      norm_adder_output[21] ? 21 :
                      norm_adder_output[20] ? 20 :
                      norm_adder_output[19] ? 19 :
                      norm_adder_output[18] ? 18 :
                      norm_adder_output[17] ? 17 :
                      norm_adder_output[16] ? 16 :
                      norm_adder_output[15] ? 15 :
                      norm_adder_output[14] ? 14 :
                      norm_adder_output[13] ? 13 :
                      norm_adder_output[12] ? 12 :
                      norm_adder_output[11] ? 11 :
                      norm_adder_output[10] ? 10 :
                      norm_adder_output[9] ? 9 :
                      norm_adder_output[8] ? 8 :
                      norm_adder_output[7] ? 7 :
                      norm_adder_output[6] ? 6 :
                      norm_adder_output[5] ? 5 :
                      norm_adder_output[4] ? 4 :
                      norm_adder_output[3] ? 3 :
                      norm_adder_output[2] ? 2 :
                      norm_adder_output[1] ? 1 :
                      norm_adder_output[0] ? 0 : 27 ;

assign final_round = (lead_one_pos == 5'd26) ? round[2] :
                     (lead_one_pos == 5'd25) ? round[1] :
                     (lead_one_pos == 5'd24) ? round[0] : 1'b0;       

assign mantissa_sham[0] = 8'd26 - lead_one_pos;
assign mantissa_sham[1] = pre_final_exponent - 1'b1;
assign index = mantissa_sham[0] >= pre_final_exponent;

assign final_mantissa = norm_adder_output << mantissa_sham[index];

assign final_exponent = (pre_final_exponent - mantissa_sham[index]) & {8{~index}} & {8{~(lead_one_pos == 6'd27)}};
assign final_rounded_mantissa = final_mantissa + {24'b0, final_round, 3'b0};
assign ultra_final_rounded_mantissa = final_rounded_mantissa >> (final_rounded_mantissa[27]);
assign ultra_final_exponent = final_exponent + {7'b0, final_rounded_mantissa[27]};
assign s = {cout, ultra_final_exponent, ultra_final_rounded_mantissa[25:3]};
//--------------------------------------

endmodule