   /*
   Parsa Nikookalam
   Moein Yousefinia
   Mojtaba Pour Ali Mohammadi
   @ Computer Architecture course of Prof. MohammadReza Movahedin
   */

   // Your main version to be completed (just complete the address decoder)

   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
   reg lw_flag;
   reg [31:0] ReadData;
   reg EN_D_led, EN_E_7seg, WEM;
   reg [1:0] RDsel;
   ////////////////////////////////////////////////////////////////////////////////////////////////////////////

   // Other parts of your cpu...

   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
   // Added control unit (address decoder)
   always @(*) begin
      RDsel = 2'bx;  // Muxes asre initialized as "x"s, to be treated as don't care as default while not given a value
      WEM   = 1'b0; // Write enables can never be "x"s or don't cares, and we want them to be "0"s as default when we don't want to write on them
      ENled = 1'b0; // Another write enable like WEM!
      if(lw_flag) begin // LW : either from memory, or from "button"
         case (AluResult)
            32'd4076 : RDsel = 2'b01
            32'd4080 : RDsel = 2'b10
            32'd4084 : RDsel = 2'b11
            default:   RDsel = 2'b00; // LW from data memory
         endcase
      end

      if(MemWrite) begin // SW : either to memory, or to "led"
      case (AluResult)
         32'd4092 : ENled = 1'b1; // SW to "led"         @ "4092"
         default:   WEM   = 1'b1; // SW to data memory
      endcase
      end
   end

   // Added datapath:
   // registers for output
   always @(posedge clk) begin
      if ( EN_D_led ) begin
         D_led  <= RD2[14:0]; // The output register "D_led" with "EN_D_led" as the enable, described here
      end
      if ( EN_E_7seg ) begin
         E_7seg <= RD2[11:0]; // The output register "E_7seg" with "EN_E_7seg" as the enable, described here
      end
   end

   // muxes for inputs and the data memory
   always @(*) begin
      case (RDsel)
         2'b00: ReadData = MemReadData;
         2'b01: ReadData = {28'b0, A_dip_lsb};
         2'b10: ReadData = {28'b0, B_dip_msb};
         2'b11: ReadData = {27'b0, C_button};
         default: ReadData = 32'hxxxx_xxxx;
      endcase
   end

   ////////////////////////////////////////////////////////////////////////////////////////////////////////////
   