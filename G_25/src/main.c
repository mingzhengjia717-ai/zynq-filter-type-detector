/*
 * main.c
 *
 *  Created on: 2025年8月5日
 *      Author: jiamingzheng
 */

#include "stdio.h"
#include "g_25pro.h"
#include "xparameters.h"
#include "xil_io.h"
#include "xuartps.h"
#include "xscugic.h"
#include "xil_exception.h"
#include <unistd.h>







#define UART_DEVICE_ID		XPAR_XUARTPS_0_DEVICE_ID//串口的器件ID

#define INTC_DEVICE_ID		XPAR_SCUGIC_SINGLE_DEVICE_ID  //中断控制器的器件ID
#define UART0_IQ_ID			59U							//串口0的中断ID


//寄存器基地址
#define g_25_pro_reg_base		XPAR_G_25PRO_0_S00_AXI_BASEADDR



#define reg0 G_25PRO_S00_AXI_SLV_REG0_OFFSET
#define reg1 G_25PRO_S00_AXI_SLV_REG1_OFFSET
#define reg2 G_25PRO_S00_AXI_SLV_REG2_OFFSET
#define reg3 G_25PRO_S00_AXI_SLV_REG3_OFFSET
#define reg4 G_25PRO_S00_AXI_SLV_REG4_OFFSET
#define reg5 G_25PRO_S00_AXI_SLV_REG5_OFFSET
#define reg6 G_25PRO_S00_AXI_SLV_REG6_OFFSET

XUartPs UartPs	;			//Uart器件的驱动实例
XScuGic Intc_inst;



void XScuGic_InterruptHandler(XScuGic *InstancePtr);
int uart_init(XUartPs *uartps);
int uart_intr_init(XScuGic *intc,XUartPs *uartps );

//中断处理函数
void uart_intr_handler();

u32 freq = 0x00000A2B;

//主函数
int main(void){

	int Status;
	G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000000);
	//G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, 0x0000218E);
	//串口初始化函数
	Status = uart_init(&UartPs);
	if (Status != XST_SUCCESS) {
		printf("UART init Failed!\r\n");
	}
	//串口中断初始化函数
	uart_intr_init(&Intc_inst,&UartPs);
	//sleep(5);
	//G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000001);
	while(1);
	return Status;


}

int uart_init(XUartPs *uartps){

	XUartPs_Config *Config;//定义Config
	int Status;
	//配置UART
	Config = XUartPs_LookupConfig(UART_DEVICE_ID);
	XUartPs_CfgInitialize(uartps, Config, Config->BaseAddress);

	//检测搭建是否正确
	Status = XUartPs_SelfTest(uartps);
	if (Status != XST_SUCCESS) {
		return XST_FAILURE;
	}

	//设置串口的工作模式
	XUartPs_SetOperMode(uartps, XUARTPS_OPER_MODE_NORMAL);

	//设置串口波特率
	XUartPs_SetBaudRate(uartps, 115200);

	//设置接收FIFO的触发阈值
	XUartPs_SetFifoThreshold(uartps,2);
	return Status;
}



int uart_intr_init(XScuGic *intc,XUartPs *uartps ){

	int Status;
	XScuGic_Config *intc_cfg;

	//查找中断控制器的配置信息并将其存在SCUGIC_cfg_ptr中，接着根据配置信息初始化中断控制器
	intc_cfg = XScuGic_LookupConfig(INTC_DEVICE_ID);
	Status = XScuGic_CfgInitialize(intc, intc_cfg,intc_cfg->CpuBaseAddress);
	if (Status != XST_SUCCESS) {
		return XST_FAILURE;
	}

	//关联中断ID和中断处理函数
	XScuGic_Connect(intc,UART0_IQ_ID,uart_intr_handler, uartps);


	//设置并打开中断异常处理功能
	Xil_ExceptionInit();
	Xil_ExceptionRegisterHandler(XIL_EXCEPTION_ID_INT, (Xil_ExceptionHandler) XScuGic_InterruptHandler,intc);
	Xil_ExceptionEnable();

	//设置uart的中断触发方式为阈值触发
	XUartPs_SetInterruptMask(uartps, XUARTPS_IXR_RXOVR);

	//使能串口中断，第一个参数是中断控制器的驱动实例，第二个参数是中断的ID号
	XScuGic_Enable(intc,UART0_IQ_ID);

	return Status;
}


void uart_intr_handler(void *CallbackRef){

	u32 rec_data = 0;//用来存放接收到的数据
	XUartPs *uart_instance_ptr = (XUartPs *)CallbackRef;
	u32 IsrStatus;
	u32 Freq_mod2;//= 0x00000000;  不能给初值！
	u32 Freq_mod3_4; //= 0x00000000;
	//u32 freq = 0x00000A2B;

	//读中断掩码寄存器和中断状态寄存器
	IsrStatus = XUartPs_ReadReg(uart_instance_ptr->Config.BaseAddress,
				   XUARTPS_IMR_OFFSET);

	IsrStatus &= XUartPs_ReadReg(uart_instance_ptr->Config.BaseAddress,
				   XUARTPS_ISR_OFFSET);

	//如果中断触发了并且是达到阈值，则为阈值中断触发
	if(IsrStatus & XUARTPS_IXR_RXOVR){
		//参数是UART的基地址
		rec_data |= XUartPs_RecvByte(uart_instance_ptr->Config.BaseAddress)<<8;
		rec_data |= XUartPs_RecvByte(uart_instance_ptr->Config.BaseAddress);
		//清除中断标志
		XUartPs_WriteReg(uart_instance_ptr->Config.BaseAddress, XUARTPS_ISR_OFFSET,
				XUARTPS_IXR_RXOVR);
	}

	//四个字节触发中断
	if(rec_data == 0xFFFF)
		{
			Freq_mod2 = 0x000010C7;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000001);
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
		}
	else if(rec_data == 0xFFFE){//-1HZ
			Freq_mod2 = Freq_mod2 - 0x00000056;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFFD){//-10HZ
			Freq_mod2 = Freq_mod2 - 0x0000035B;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFFC){//-100HZ
			Freq_mod2 = Freq_mod2 - 0x0000218E;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFFB){//-1000HZ
			Freq_mod2 = Freq_mod2 - 0x00014F8C;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFF8){//+1HZ
			Freq_mod2 = Freq_mod2 + 0x00000056;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFF7){//+10HZ
			Freq_mod2 = Freq_mod2 + 0x0000035B;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFF6){//+100HZ
			Freq_mod2 = Freq_mod2 + 0x0000218E;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFF5){//+1000HZ
			Freq_mod2 = Freq_mod2 + 0x00014F8C;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFFA){//7000HZ
			Freq_mod2 = 0x00092CCF;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFF9){//1MHZ
			Freq_mod2 = 0x051EB852;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFE7){ //-10000Hz
			Freq_mod2 = Freq_mod2-0x000D1B71;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}
	else if(rec_data == 0xFFE6){//+10000Hz
			Freq_mod2 = Freq_mod2+0x000D1B71;
			G_25PRO_mWriteReg(g_25_pro_reg_base,reg1, Freq_mod2);
	}

	else if(rec_data == 0xFFE8){
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000000);
	}


	//第三问
	else if(rec_data == 0xFFF4){

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000002);	//使能34
				//初始1KHz
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, 0x00014F8C);//

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg2, 0x00002AF7);  //2Vpp
	}
	else if(rec_data == 0xFFF3){//退出第3问，使能拉低
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000000);
	}

	//第四问
	else if(rec_data == 0xFFEC){//mod34_en拉高,默认输出1000Hz,峰峰值1v
		Freq_mod3_4 = 0x00014F8C;

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000002);//使能34

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg2, 0x00002AF7);
	}
	else if(rec_data == 0xFFF2){   //+1Hz
		Freq_mod3_4 = Freq_mod3_4 + 0x00000056;
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);
	}
	else if(rec_data == 0xFFF1){    //+10Hz
		Freq_mod3_4 = Freq_mod3_4 + 0x0000035B;
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);
	}
	else if(rec_data == 0xFFF0){   //+100Hz
		Freq_mod3_4 = Freq_mod3_4 + 0x0000218E;
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);
	}
	else if(rec_data == 0xFFEF){  //+1000Hz
		Freq_mod3_4 = Freq_mod3_4 + 0x00014F8C;
		//Freq_mod3_4 = 0x0003EEA4;
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);
		//G_25PRO_mWriteReg(g_25_pro_reg_base,reg2, 0x80E7);
	}


	else if(rec_data == 0xFFE5){   //-1Hz
		Freq_mod3_4 = Freq_mod3_4 - 0x00000056;
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);
	}
	else if(rec_data == 0xFFEB){    //-10Hz
		Freq_mod3_4 = Freq_mod3_4 - 0x0000035B;
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);
	}
	else if(rec_data == 0xFFEA){   //-100Hz
		Freq_mod3_4 = Freq_mod3_4 - 0x0000218E;
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);
	}
	else if(rec_data == 0xFFE9){  //-1000Hz
		Freq_mod3_4 = Freq_mod3_4 - 0x00014F8C;
		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, Freq_mod3_4);
	}

	else if(rec_data == 0xFFED){  //拉低MOD34_en

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000000);
	}




	//发挥第一问

	else if(rec_data == 0xFFE4){  //

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000004);
	}


	else if(rec_data == 0xFFE3){  //

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000000);
	}



	//发挥第二问

	else if(rec_data == 0xFFE2){  //

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000008);
	}
	else if(rec_data == 0xFFE1){  //

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg5, 0x00000000);
	}




	else{

		G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, rec_data);

		//G_25PRO_mWriteReg(g_25_pro_reg_base,reg3, rec_data);
	}



	//下一个从0xffe4开始写，上面最小的是e5

	//G_25_mWriteReg(g_25_baseaddr, reg_0, freq);
	/*else if(rec_data == 0x02){

		LED_TEST_mWriteReg(led_test_baseaddr, led_test_reg0, 0x00000000);

	}*/




}
