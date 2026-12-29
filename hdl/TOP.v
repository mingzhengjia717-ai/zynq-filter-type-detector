module TOP(
    //input            clock_165M,
    input            sys_clk,
    input            sys_rst_n,
    
    //input   [31:0]       freq,
    /***************Module2***************/
     input          en_mod2,      //reg5[0]
     input    [31:0]      freq_mod2,//reg1
     /**********************************/
     
     
     /*************Module3,4*************/
    input           en_mod3_4,  //reg5[1]
    input          [15:0] lookfor_freq_addr, //reg2低16位 //由串口给出不同频率增益的地址，16位宽
    input    [31:0]       freq_mod3_4, //reg3
    /*************************************/
    
    
        /*********************Pro**************/
    input           start_sweep,        //扫频模块使能信号  reg5[2]  
    input           [13:0]Ad_data_top,
    

//    output              AD_clk,
//    output              DA_clk,
    
    
        //滤波器类型
    output  [3:0]           type_of_weizhi,    
    
    output   [13:0]      out_wave_data 
    );
  
    
    
   wire [13:0]     mod2_wave;
    
    
   reg   [13:0]     selected_wave;
    

    //Module2的波形输出端
     Sin_test Sin_inst(
        .clk_out_165M  (sys_clk), //是50M，不是165M!!
        .rst_n         (sys_rst_n),
        .Fword         (freq_mod2),
        .sin_data      (mod2_wave)
    );
    
   /*******************题目三四*******************/
    wire   [7:0] mod3__4_wave;
    wire   [7:0] gain_mod3_4;//送入乘法器的增益
    wire signed [7:0] mod3__4_wave_signed;
    
    
    Lookfor_gain gain_inst (
            .clka(sys_clk),    // input wire clka
            .addra(lookfor_freq_addr),  // input wire [15 : 0] addra
            .douta(gain_mod3_4)  // output wire [7 : 0] douta  //
);
    
    //正弦波
      Sin_mod34 sin_mod3_4_inst(
        .clk_out_165M   (sys_clk),
        .rst_n          (sys_rst_n), 
        .Fword          (freq_mod3_4),
        .sin_data       (mod3__4_wave)
      )  ;
      
      //有符号的波形数据
      //assign mod3__4_wave_signed =   mod3__4_wave - 6'd41;
       
      // wire signed [15:0]mod3_4_mult_wave;
      //增益和波的数据相乘得到真正输出的波
      wire [13:0] mod3_4_mult_wave_unsigned;
      
      mod_3_4_mult mod_3_4_mult_inst (
             .CLK(sys_clk),  // input wire CLK
             .A(mod3__4_wave),      // input wire [7 : 0] A
             .B(gain_mod3_4),      // input wire [7 : 0] B
             .P(mod3_4_mult_wave_unsigned)      // output wire [15 : 0] P，，最终的波形
    );
      
      //题目3，4最终的波形
        //assign mod3_4_mult_wave_unsigned = mod3_4_mult_wave + 8196;
        
        
        
       /*********************发挥部分*******************************/ 
        
               //扫频模块使能信号
    wire sweep_en_flag;
    //扫频模块除能信号
    wire dis_flag;
    

    
    
    wire   sweep_module_start;
    
    wire ram_wr_en_top;
    wire ram_rd_en_top;
    //控制扫频波模块的模块
        sweep_module_control sweep_module_inst(
            .start_sweep           (start_sweep),
            .clk                   (sys_clk),
           // .rst_n                 (rst_n),
            .sweep_dis             (dis_flag),
            .sweep_module_start    (sweep_module_start),
            .ram_wr_en              (ram_wr_en_top),
            .ram_rd_en              (ram_rd_en_top)
              
    );    
    
    
    wire [13:0]wave_sweep;
    
   wire [15:0]ram_wr_addr;
   wire [15:0]test_ram_in_data;
   
   wire [13:0]AD_data_max;
   wire [13:0]ture_ad_data;
   assign ture_ad_data = {Ad_data_top[0],Ad_data_top[1],Ad_data_top[2],Ad_data_top[3],Ad_data_top[4],Ad_data_top[5],Ad_data_top[6],Ad_data_top[7],
   Ad_data_top[8],Ad_data_top[9],Ad_data_top[10],Ad_data_top[11],Ad_data_top[12],Ad_data_top[13]};
   
    //例化扫频波模块
    Sin_sweep sin_inst_1(
        .clk_50M   (sys_clk),
        .rst_sweep_en   (start_sweep),
        .sin_sweep_en   (sweep_module_start),
        .sin_data       (wave_sweep),           //扫频波
        .dis_flag       (dis_flag),
        .AD_data        (ture_ad_data),
        .ram_wr_addr    (ram_wr_addr),
        .AD_data_max    (AD_data_max)
       // .ram_wr_addr (test_ram_in_data)
    );
    
    
    // 例化简单双端口RAM
    
    double_ram_detecter double_ram_inst(
       .clk             (sys_clk),
       .wr_en           (ram_wr_en_top),
       .rd_en           (ram_rd_en_top),
       .wr_addr         (ram_wr_addr),
       .rd_addr_en        (dis_flag),
       .ram_in_data     (AD_data_max),///找到的最大的波形电压值并写入表中
                       
       .type_weizhi     (type_of_weizhi)
    );  
    
    
    
    
    
    
    
    
//      //选择输出的波形
//    always@(posedge sys_clk)
//        if(start_sweep)
//            selected_wave <= wave_sweep;         
//        else 
//            selected_wave <= 14'd0;
            
            
//    assign  out_wave_data = selected_wave;
    

        
        
        
        
        
        
        
        
        
        
        
        
        
    
      //选择输出的波形
    always@(posedge sys_clk)
        if(en_mod2 == 1)
            selected_wave <= mod2_wave;
        else if(en_mod3_4 == 1)    
            selected_wave <= mod3_4_mult_wave_unsigned;
        else if (start_sweep)
            selected_wave <= wave_sweep;
        else 
            selected_wave <= 13'd0;
            
            
    assign  out_wave_data = selected_wave;
    
    
    
    
    
    
endmodule