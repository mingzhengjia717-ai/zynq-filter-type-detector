module double_ram_detecter(
        input clk,
        input wr_en,
        input rd_en,
        input  [12:0]wr_addr,
        input  rd_addr_en,
        input   [13:0] ram_in_data,

        output reg [3:0] type_weizhi
    );
    
    reg [12:0]rd_addr;
    
    
    
    //读地址的递增
    always@(posedge clk )begin
        if(rd_addr_en == 0)
            rd_addr <= 13'd0;
        else if(rd_addr == 13'd2998)
            rd_addr <= 13'd2998;
        else 
            rd_addr <=rd_addr+1'b1;
      end     
      
      
    wire    [13:0]data_ram_out;
    
    
    //操控简单双端口RAM
    double_ram_detect your_instance_name (
            .clka(clk),    // input wire clka
            .wea(wr_en),      // input wire [0 : 0] wea
            .addra(wr_addr),  // input wire [12 : 0] addra
            .dina(ram_in_data),    // input wire [13 : 0] dina
            .clkb(clk),    // input wire clkb
            .enb(rd_en),      // input wire enb
            .addrb(rd_addr),  // input wire [12 : 0] addrb
            .doutb(data_ram_out)  // output wire [13 : 0] doutb
);
    
    
    //保存低频段的，中频段，高频段的数据
    reg [13:0]data_low;
    reg [13:0]data_mid;
    reg [13:0]data_high;
    
    
    
    always@(posedge clk )begin
        if (rd_addr == 12'd15)
            data_low <= data_ram_out;
        else if(rd_addr == 12'd1500)
            data_mid <= data_ram_out;
        else if (rd_addr == 13'd2980)
            data_high <= data_ram_out;
    end
    
    
    //判断滤波器类型
    always@(posedge clk )begin
    if(rd_addr_en == 0)
        type_weizhi <= 4'd0;        
    else if(rd_addr == 13'd2997)
          begin
            if((data_low  > data_mid  )&&(data_mid >data_high))
                type_weizhi = 4'b0001;//低通
            else if((data_low < data_mid )&&(data_mid < data_high))
                type_weizhi = 4'b0010;//高通
            else if((data_low < data_mid )&&(data_mid > data_high))
                type_weizhi = 4'b0100;//带通        
             else if((data_low > data_mid )&&(data_mid < data_high))
                type_weizhi = 4'b1000;//带阻  
             else 
                   type_weizhi = 4'b1111;  
        end
    
    end
    
    
endmodule

