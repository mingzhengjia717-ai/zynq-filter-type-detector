//写一个控制模块来控制扫频模块
module sweep_module_control(
        input start_sweep,
        input clk,
        //input rst_n,
        input sweep_dis,
        output reg sweep_module_start,

        //RAM模块使能信号
       // output reg ram_en
        output reg ram_wr_en,
        output reg ram_rd_en
    );
    

    
    
    
    //扫频模块使能及RAM写使能
        always@(posedge clk)begin
            if(sweep_dis == 1) begin
                sweep_module_start <= 0;
                   ram_wr_en <= 0;
             end
             else if(start_sweep == 0)
                begin
                        sweep_module_start <= 0;
                        ram_wr_en <= 0;
                end
            else if(start_sweep == 1)
                 begin
                         sweep_module_start <= 1;
                         ram_wr_en <= 1;
                    end
           end
          
          
     //当写扫频模块除能信号拉高时，     
        always@(posedge clk)begin
             if(sweep_dis == 1)
                ram_rd_en <= 1;
              else
                ram_rd_en <= 0;
         end
          
       

         
         
         
//     // 当扫频模块开启时RAM就使能，即使扫频模块结束也是   
//        always@(posedge clk or negedge rst_n)begin
//        if(!rst_n)
//            ram_en <= 0;
//        else if(sweep_module_start == 1)
//            ram_en <= 1;
//        else
//           ram_en <= ram_en;
//         end
    
    
    
    
    
    
    
    
    
    
    
endmodule
