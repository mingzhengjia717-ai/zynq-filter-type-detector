module Moudle_2(
        input clk_mod2_50M,
        input rst_n,
        input [31:0]freq_mod2,

        output [13:0]out_wave_mod2

    );
    
        //wire [31:0]Fword;
        wire [11:0]Pword;//???4096
        
        //assign Fword = 911053669;//165Mhz 35Mhz
        assign Pword = 0;
        
        

        reg[31:0]Fword_r;
        always@(posedge clk_mod2_50M )
             Fword_r <= freq_mod2;
 
        reg[11:0]Pword_r;//4096
         always@(posedge clk_mod2_50M)
                Pword_r <= Pword;    
        
        reg[31:0]Freq_ACC;
        always@(posedge clk_mod2_50M or negedge rst_n )
        if(!rst_n)
          Freq_ACC <= 0;
        else    
             Freq_ACC <=  Fword_r+Freq_ACC;        
        wire [11:0]Rom_Addr;
        assign Rom_Addr = Freq_ACC[31:20]+Pword_r;
    
    
    Sin_mod2 sin_mod2_inst (
  .clka(clk_mod2_50M),    // input wire clka
  .addra(Rom_Addr),  // input wire [11 : 0] addra
  .douta(out_wave_mod2)  // output wire [13 : 0] douta
);
    
    
    
endmodule
