module Sin_sweep(
//100~50Khz
        input rst_sweep_en,
        input clk_50M,
        input sin_sweep_en,
       
//input rst_n,
        output [13:0]sin_data,
        output  reg dis_flag,
        
        //采集ADC的反馈信号,RAM部分
        input   [13:0]AD_data,
        
//        output reg       ram_wr,//控制RAM是写还是读
        output  reg [12:0]ram_wr_addr,//RAM写地址深度4999
        output   reg    [13:0]AD_data_max
//        output      gain   
        //utput reg [15:0]   freq_count
    );
        localparam cnt_max = 20'd999999;
        
        
   
        
        //wire [31:0]Fword;
        wire [11:0]Pword;//深度4096
        
        reg [31:0]Fword;
        //assign Fword = 32'd26030;
        //assign Fword = 911053669;//165Mhz 35Mhz
        assign Pword = 0;
        
        
     //频率控制字同步寄存器,把Fword送到寄存器里
        reg[31:0]Fword_r;
        always@(posedge clk_50M )//每个时钟都赋值一次，当Fword变化时，输出的波的频率也立即变化
             Fword_r <= Fword;
        //相位控制字同步寄存器,把Pword送到寄存器里//ROM表的位宽是12
        reg[11:0]Pword_r;//4096
         always@(posedge clk_50M)
                Pword_r <= Pword;    
        //相位累加寄存器
        reg[31:0]Freq_ACC;
        always@(posedge clk_50M  )
        if(sin_sweep_en == 0)
          Freq_ACC <= 0;
        else  
            if(sin_sweep_en == 1)  
             Freq_ACC <=  Fword_r+Freq_ACC;      
        //波形数据表地址    
        wire [11:0]Rom_Addr;//4096深度
        assign Rom_Addr = Freq_ACC[31:20]+Pword_r;
        
        
            Sin_pro Sin_pro_inst (
                .clka(clk_50M),    // input wire clka
                .addra(Rom_Addr),  // input wire [11 : 0] addra
                .douta(sin_data)  // output wire [13 : 0] douta
);
        
 /*********************************************************************************/       
        //扫频设置
        //每个频率的波持续的时间不一样，初始时1000hz,截止是500Khz,步进100hz
        reg [19:0]count;//计数器，因为5ms变化一次，所以计数器计数到249999时清零
        //reg [17:0]count_set;
        
        //计数当前为第几个频率段
        //要采4999个点，freq_count最大计数到4999
        /*(* INIT = "0" *)*/reg  [15:0]  freq_count;
         
         
         //计数器的变化
        always@(posedge clk_50M )
            if(sin_sweep_en == 0 )
                count <= 0;
            else if(count == cnt_max-1)
               count <= 18'd0;
            else
                count <= count + 1'd1;
                
                
                
          //频率控制字的变化      
         always@(posedge clk_50M )
            if(sin_sweep_en == 0 )
                Fword <= 32'd8591;
            else if(count == cnt_max-1)
                Fword <= Fword+32'd8591;
              else
                Fword <= Fword;  
                
                
                
          //频率计数值变化  

            always@(posedge clk_50M ) begin
                 if(sin_sweep_en == 0 ) begin
                      freq_count <= 1'd0;
                  end else if (count == cnt_max-1) begin  // 最多计数到4999
                      freq_count <= freq_count + 1'd1;
                  end 
                 else if(freq_count == 13'd2998)
                          freq_count <= 13'd2998;
            end    
               
                
                                
               
            //扫频完成后扫频模块就除能
        always@(posedge clk_50M )
                 if(rst_sweep_en == 0 ) begin
                      dis_flag <= 1'd0;
                  end
            else if(freq_count == 16'd2998)
                dis_flag <= 1;
            else 
                dis_flag <= dis_flag; 
            
            
            
            
 /**********************RAM设置  ****************************/ 
              
            

            
            
            
            
            //找到ADC输入的最大值
             always@(posedge clk_50M )begin
            if(sin_sweep_en == 0)
                AD_data_max <= 14'd0;
             else if(count >=16'd10 && count <= 20'd999996)
             begin
                    if (AD_data > AD_data_max)
                         begin
                             AD_data_max <= AD_data; // 如果新数据更大，更新最大值
                         end 
                    else begin
                        AD_data_max <= AD_data_max; // 否则保持当前最大值
                       end
                    end
                else if(count == 20'd6)
                    AD_data_max <= 14'd0;
            end
            
            //每个频率点的增益输出
            //assign gain = AD_data_max/14'd16383;
            
            
            //写地址递增
              always@(posedge clk_50M )
                begin
                   if(rst_sweep_en == 0)begin
                        ram_wr_addr <= 1'd0;
                     end 
                     else if (count == cnt_max-1) begin  // 
                         ram_wr_addr <= ram_wr_addr + 1'd1;
                     end
//                      else
//                            ram_wr_addr <= ram_wr_addr;
                     end
 
 
 
 
 
         
        

        
    
    
endmodule
