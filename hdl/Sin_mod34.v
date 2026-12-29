

module Sin_mod3_4(
    input clk_out_165M,   
    input rst_n,          
    input [31:0]Fword,    
    output [7:0]sin_data     

    );
    
    
           //wire [31:0]Fword;
        wire [11:0]Pword;//???4096
        
        //assign Fword = 911053669;//165Mhz 35Mhz
        assign Pword = 0;
        
        

        reg[31:0]Fword_r;
        always@(posedge clk_out_165M )
             Fword_r <= Fword;
 
        reg[11:0]Pword_r;//4096
         always@(posedge clk_out_165M)
                Pword_r <= Pword;    
        
        reg[31:0]Freq_ACC;
        always@(posedge clk_out_165M or negedge rst_n )
        if(!rst_n)
          Freq_ACC <= 0;
        else    
             Freq_ACC <=  Fword_r+Freq_ACC;        
        wire [11:0]Rom_Addr;
        assign Rom_Addr = Freq_ACC[31:20]+Pword_r;
        
        Sin_mod3_4 Sin_mod3_4_inst
         (
          .clka(clk_out_165M),    // input wire clka
          .addra(Rom_Addr),  // input wire [11 : 0] addra
          .douta(sin_data)  // output wire [7 : 0] douta
        );
        
endmodule
