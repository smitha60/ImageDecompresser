`ifndef DEFINE_STATE

// for top state - we have more states than needed
typedef enum logic [1:0] {
	S_IDLE,
	S_UART_RX, 
	S_MS1, //MS1
	S_MS2  //MS2
} top_state_type;

//defining new states for MS1
typedef enum logic [3:0] {
	S_MS1_IDLE,
	S_MS1_S0,
	S_MS1_S1,
	S_MS1_S2,
	S_MS1_S3,
	S_MS1_S4,
	S_MS1_S5,
	S_MS1_S6,
	S_MS1_M0,
	S_MS1_M1,
	S_MS1_M2,
	S_MS1_M3,
	S_MS1_M4,
	S_MS1_M5,
	S_MS1_END
} MS1_state_type;

//defining new states for MS2
typedef enum logic [5:0] {
	S_MS2_IDLE,
	S_MS2_IDLE1,
	S_MS2_IDLE2,
	S_MS2_FS_S0,
	S_MS2_CT_IDLE0,
	S_MS2_CT_IDLE1,
	S_MS2_CT_S0,
	S_MS2_CT_S1,
	S_MS2_CT_S2,
	S_MS2_CT_S3,
	S_MS2_CS_IDLE0,
	S_MS2_CS_IDLE1,
	S_MS2_CS_CC0,
	S_MS2_CS_CC1,
	S_MS2_CS_CC2,
	S_MS2_CS_CC3,
	S_MS2_CS_CC4,
	S_MS2_CS_CC5,
	S_MS2_CS_CC6,
	S_MS2_CS_CC7,
	S_MS2_CS_LO0,
	S_MS2_CS_LO1,
	S_MS2_CS_LO2,
	S_MS2_WS_IDLE0,
	S_MS2_WS_IDLE1,
	S_MS2_WS_CC0,
	S_MS2_WS_CC1,
	S_MS2_WS_LO0,
	S_MS2_WS_LO1,
	S_MS2_WAIT0,
	S_MS2_WAIT1
} MS2_state_type;

typedef enum logic [1:0] {
	S_RXC_IDLE,
	S_RXC_SYNC,
	S_RXC_ASSEMBLE_DATA,
	S_RXC_STOP_BIT
} RX_Controller_state_type;

typedef enum logic [2:0] {
	S_US_IDLE,
	S_US_STRIP_FILE_HEADER_1,
	S_US_STRIP_FILE_HEADER_2,
	S_US_START_FIRST_BYTE_RECEIVE,
	S_US_WRITE_FIRST_BYTE,
	S_US_START_SECOND_BYTE_RECEIVE,
	S_US_WRITE_SECOND_BYTE
} UART_SRAM_state_type;

typedef enum logic [3:0] {
	S_VS_WAIT_NEW_PIXEL_ROW,
	S_VS_NEW_PIXEL_ROW_DELAY_1,
	S_VS_NEW_PIXEL_ROW_DELAY_2,
	S_VS_NEW_PIXEL_ROW_DELAY_3,
	S_VS_NEW_PIXEL_ROW_DELAY_4,
	S_VS_NEW_PIXEL_ROW_DELAY_5,
	S_VS_FETCH_PIXEL_DATA_0,
	S_VS_FETCH_PIXEL_DATA_1,
	S_VS_FETCH_PIXEL_DATA_2,
	S_VS_FETCH_PIXEL_DATA_3
} VGA_SRAM_state_type;

parameter 
   VIEW_AREA_LEFT = 160,
   VIEW_AREA_RIGHT = 480,
   VIEW_AREA_TOP = 120,
   VIEW_AREA_BOTTOM = 360;

`define DEFINE_STATE 1
`endif
