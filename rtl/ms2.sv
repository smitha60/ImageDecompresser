`timescale 1ns/100ps
`ifndef DISABLE_DEFAULT_NET
`default_nettype none
`endif

`include "define_state.h"

module ms2(
	input logic Clock,
	input logic resetn,
	input logic Enable,
	output logic finished,
	
	input logic [15:0]SRAM_read_data,
	output logic [17:0]SRAM_address,
	output logic [15:0]SRAM_write_data,
	output logic SRAM_we_n
);



	parameter YUV_ADDR = 18'd76800, U_ADDR = 18'd38400, V_ADDR = 18'd57600;
	
	logic [6:0]address_a[2:0];
	logic [6:0]address_b[2:0];

	logic [31:0]write_data_a[2:0];
	logic [31:0]write_data_b[2:0];
	logic write_enable_a[2:0];
	logic write_enable_b[2:0];
	logic [31:0]read_data_a[2:0];
	logic [31:0]read_data_b[2:0];

	logic [4:0] row_count;
	logic [4:0] col_count;
	logic [5:0] block_count;
	logic [17:0] YUV_offset;
	logic [15:0] YUV_reg;
	logic [63:0] S_reg;
	logic first_flag;
	logic fs_flag;
	logic ws_flag;
	logic tdone_flag;
	logic [31:0]t;
	logic firstS_flag;

	logic[6:0] c_0;
	logic[6:0] c_1;
	logic[6:0] c_2;

	logic[15:0] read_c0;
	logic[15:0] read_c1;
	logic[15:0] read_c2;

	logic[15:0] c0_delay;
	logic[15:0] c1_delay;
	logic[15:0] c2_delay;

	logic [31:0]OP1[2:0];
	logic [31:0]OP2[2:0];
	
	logic [63:0]MUL[2:0];
	
	MS2_state_type state;



// instantiate RAM0
// S' top half S bottom half
dual_port_RAM0 RAM_inst0 (
	.address_a ( address_a[0] ),
	.address_b ( address_b[0] ),
	.clock ( Clock ),
	.data_a ( write_data_a[0] ),
	.data_b ( write_data_b[0] ),
	.wren_a ( write_enable_a[0] ),
	.wren_b ( write_enable_b[0] ),
	.q_a ( read_data_a[0] ),
	.q_b ( read_data_b[0] )
	);

// instantiate RAM1
// Compute T (T = S' * C) bottom half
dual_port_RAM1 RAM_inst1 (
	.address_a ( address_a[1] ),
	.address_b ( address_b[1] ),
	.clock ( Clock ),
	.data_a ( write_data_a[1] ),
	.data_b ( write_data_b[1] ),
	.wren_a ( write_enable_a[1] ),
	.wren_b ( write_enable_b[1] ),
	.q_a ( read_data_a[1] ),
	.q_b ( read_data_b[1] )
	);

// instantiate RAM2
// 
// stores t bottom half
dual_port_RAM2 RAM_inst2 (
	.address_a ( address_a[2] ),
	.address_b ( address_b[2] ),
	.clock ( Clock ),
	.data_a ( write_data_a[2] ),
	.data_b ( write_data_b[2] ),
	.wren_a ( write_enable_a[2] ),
	.wren_b ( write_enable_b[2] ),
	.q_a ( read_data_a[2] ),
	.q_b ( read_data_b[2] )
	);
	
	always_ff@(posedge Clock, negedge resetn) begin
		if(resetn == 1'b0) begin
			row_count <= 1'd0;
			col_count <= 1'd0;
			block_count <= 1'd0;
			SRAM_we_n <= 1'd1;
			fs_flag <= 1'd0;
			YUV_offset <= 1'd0;
			c_0 <= 1'd0;
			c_1 <= 1'd0;
			c_2 <= 1'd0;
			t <= 1'd0;
			S_reg <= 1'd0;
			address_a[1] <= 1'd0;
			address_b[1] <= 1'd0;
			address_a[2] <= 1'd0;
			address_b[2] <= 1'd0;
			firstS_flag <= 1'd0;
			write_enable_a[0] <= 1'b0;
			write_enable_b[0] <= 1'b0;
			write_enable_a[1] <= 1'b0;
			write_enable_b[1] <= 1'b0;
			write_enable_a[2] <= 1'b0;
			write_enable_b[2] <= 1'b0;
			SRAM_write_data <= 1'd0;
			ws_flag <= 1'd0;
			SRAM_address <= 1'd0;
			tdone_flag <= 1'd0;
		end else begin
			case (state)
				S_MS2_IDLE: begin
					
					
					if(Enable && ~finished) begin 
						fs_flag <= 1'd0;
						firstS_flag <= 1'd0;
						c_0 <= 1'd0;
						c_1 <= 1'd0;
						c_2 <= 1'd0;
						t <= 1'd0;
						S_reg <= 1'd0;
						address_a[1] <= 1'd0;
						address_b[1] <= 1'd0;
						address_a[2] <= 1'd0;
						address_b[2] <= 1'd0;
						
						write_enable_a[0] <= 1'b0;
						write_enable_b[0] <= 1'b0;
						write_enable_a[1] <= 1'b0;
						write_enable_b[1] <= 1'b0;
						write_enable_a[2] <= 1'b0;
						write_enable_b[2] <= 1'b0;
						SRAM_write_data <= 1'd0;
						ws_flag <= 1'd0;
						tdone_flag <= 1'd0;

						SRAM_we_n <= 1'b1;
						col_count <= 1'd0; // 1st val
						row_count <= 1'd0;
						SRAM_address <= YUV_ADDR + YUV_offset; // S'0
						address_a[0] <= 1'd0;
						state <= S_MS2_IDLE1;
					end
				end
				S_MS2_IDLE1: begin
					SRAM_address <= SRAM_address + 1'd1; //S'1
					col_count <= col_count + 1'd1; //2
					firstS_flag <= 1'd0;
					state <= S_MS2_IDLE2;
				end
				S_MS2_IDLE2: begin 
					SRAM_address <= SRAM_address + 1'd1; //S'2
					col_count <= col_count + 1'd1; //3
					state <= S_MS2_FS_S0;
				end
				S_MS2_FS_S0: begin
					SRAM_address <= SRAM_address + 1'd1;
					
					col_count <= col_count + 1'd1; //4, 5, 6, 7
					
					//EO cc write to dp ram {YUV0, YUV1}
					if(fs_flag) begin
						write_enable_a[0] <= 1'd1;
						write_data_a[0] <= {YUV_reg, SRAM_read_data};
						fs_flag <= ~fs_flag;
					end else begin
						if(firstS_flag)begin //activates every other element, resulting in address a 0 0 1 1 2 2 3 3 etc over each cc
							address_a[0] <= address_a[0] + 1'd1;
						end else begin 
							firstS_flag <= 1'd1;
						end
						write_enable_a[0] <= 1'b0;
						YUV_reg <= SRAM_read_data;
						fs_flag <= ~fs_flag;
					end


					if(col_count == 4'd7) begin
						row_count <= row_count + 1'd1;
						col_count <= 1'd0;
						if(SRAM_address < 18'd153600)begin //Y blocks
							SRAM_address <= SRAM_address + 9'd313;
						end else begin //UV blocks
							SRAM_address <= SRAM_address + 8'd153;
						end
						if(row_count == 3'd7) begin //block ends
							row_count <= 1'd0;
							col_count <= 2'd0; //plus 2 on next cc anyway
							state <= S_MS2_WAIT0;
						end
					end
				end
				S_MS2_WAIT0:begin 
					address_a[0] <= address_a[0] + 1'd1;
					
					YUV_reg <= SRAM_read_data;
					fs_flag <= ~fs_flag;

					write_enable_a[0] <= 1'd0;
					
					state <= S_MS2_WAIT1;
				end
				S_MS2_WAIT1: begin 
					write_enable_a[0] <= 1'd1;
					write_data_a[0] <= {YUV_reg, SRAM_read_data};

					state <= S_MS2_CT_IDLE0;
				end
				S_MS2_CT_IDLE0: begin
					write_enable_a[0] <= 1'd0;
					c_0 <= 1'b0;
					c_1 <= 4'd8;
					t <= 1'd0;
					tdone_flag <= 0;
					address_a[0] <= 1'd0;
					state <= S_MS2_CT_IDLE1;
				end
				S_MS2_CT_IDLE1: begin
					address_a[0] <= address_a[0] + 4'd1;
					c_0 <= c_0 + 5'd16;
					c_1 <= c_1 + 5'd16;
					col_count <= col_count + 2'd2;
					address_b[1] <= 7'd64;
					address_b[2] <= 7'd64;
					state <= S_MS2_CT_S0;
				end /*
				S_MS2_CT_IDLE2: begin 
					// recieve first value
					t <= t + MUL[0] + MUL[1]; //s'0 s'1
					address_a[1] <= address_a[1] + 1'd1;
					c_0 <= c_0 + 5'd16;
					c_1 <= c_1 + 5'd16;
					col_count <= col_count + 2'd2; 
				end
				S_MS2_CT_IDLE3: begin 
					t <= t + MUL[0] + MUL[1]; //s'2 s'3
					col_count <= col_count + 2'd2;
					address_a[1] <= address_a[1] + 1'd1;
					c_0 <= c_0 + 5'd16;
					c_1 <= c_1 + 5'd16;
				end
				S_MS2_CT_IDLE4: begin 
					col_count <= 1'd0;
					t <= t + MUL[0] + MUL[1]; //s'2 s'3
					address_a <= 
				end */
				S_MS2_CT_S0: begin
					t <= MUL[0] + MUL[1];
					
					write_enable_b[1] <= 1'd0;
					write_enable_b[2] <= 1'd0;
					write_enable_a[0] <= 1'd0;
					//incrementing S' and C
					address_a[0] <= address_a[0] + 4'd1;
					c_0 <= c_0 + 5'd16;
					c_1 <= c_1 + 5'd16;

					col_count <= col_count + 2'd2;
					
					if(tdone_flag) begin 
						write_enable_b[1] <= 1'd1;
						write_data_b[1]	<= $signed(($signed(t) >>> 5'd8));
						write_enable_b[2] <= 1'd1;
						write_data_b[2]	<= $signed(($signed(t) >>> 5'd8));
					end

					if(address_b[1] == 9'd127) begin     //////////if T is finished//////////////////possible bug
						state <= S_MS2_CS_IDLE0;
						col_count <= 2'd2;
						t <= 0;
					end else begin 
						state <= S_MS2_CT_S1;
					end
				end
				S_MS2_CT_S1: begin //
					t <= t + MUL[0] + MUL[1];
					
					address_a[0] <= address_a[0] + 1'd1;
					c_0 <= c_0 + 5'd16;
					c_1 <= c_1 + 5'd16;

					write_enable_b[1] <= 1'd0;
					write_enable_b[2] <= 1'd0;
					
					state <= S_MS2_CT_S2;
					
				end
				S_MS2_CT_S2: begin 
					t <= t + MUL[0] + MUL[1];

					if(tdone_flag)begin
						address_b[1] <= address_b[1] + 1'd1; ////// possible bug might write to +1 of what its meant to write to
						address_b[2] <= address_b[2] + 1'd1;
					end

					col_count <= 1'b0;
					
					address_a[0] <= address_a[0] - 3'd3;
					
					c_0 <= c_0 - 6'd47;
					c_1 <= c_1 - 6'd47;

					row_count <= row_count + 1'd1;
					
					if(row_count == 3'd7) begin //row of t finished
						address_a[0] <= address_a[0] + 1'd1; //advance S' to next row
						c_0 <= 1'd0; //return c0 and c1 to c 00 and c 10 respectively
						c_1 <= 4'd8;
						row_count <= 1'd0; //reset row count
					end

					state <= S_MS2_CT_S3;
				end
				S_MS2_CT_S3: begin 
					t <= t + MUL[0] + MUL[1];

					address_a[0] <= address_a[0] + 1'd1;
					c_0 <= c_0 + 5'd16;
					c_1 <= c_1 + 5'd16;
					
					tdone_flag <= 1'd1;
					state <= S_MS2_CT_S0;
				end
				S_MS2_CS_IDLE0: begin
					write_enable_a[0] <= 1'd0;
					write_enable_b[0] <= 1'd0;
					write_enable_a[1] <= 1'd0;
					write_enable_b[1] <= 1'd0;
					write_enable_a[2] <= 1'd0;
					write_enable_b[2] <= 1'd0;

					address_a[0] <= 7'd64;

					address_a[1] <= 8'd64; // T 00
					address_b[1] <= 8'd72; // T 10
					address_a[2] <= 8'd80; // T 20   

					row_count <= 1'd1;
					col_count <= 1'd0;
					first_flag <= 0;

					c_0 <= 8'd64; //c^t 0 0
					c_1 <= 8'd65; //c^t 0 1
					c_2 <= 8'd66; // c^t 0 2
					
					t <= 1'd0;

					state <= S_MS2_CS_IDLE1;
					
				end
				S_MS2_CS_IDLE1: begin
					//C addressing
					c_0 <= c_0 + 3'd3; 
					c_1 <= c_1 + 3'd3;
					c_2 <= c_2 + 3'd3;

					col_count <= col_count + 3'd3;
					
					//T addressing
					address_a[1] <= address_a[1] + 6'd24;
					address_b[1] <= address_b[1] + 6'd24;
					address_a[2] <= address_a[2] + 6'd24;

					//SRAM_address <= YUV_offset;
					state <= S_MS2_CS_CC0;
				end
				//// add states after this
				S_MS2_CS_CC0: begin //start recieving addresses
					// S accumulation
					t <= MUL[0] + MUL[1] + MUL[2];

					write_enable_a[0] <= 1'd0;

					//C addressing
					c_0 <= c_0 + 3'd3; 
					c_1 <= c_1 + 3'd3;

					// T addressing
					address_a[1] <= address_a[1] + 6'd24;
					address_b[1] <= address_b[1] + 6'd24;

					if(row_count == 4'd8) begin // if end of row move to next row (changes both C and T addressing)
						row_count <= 1'd0;
						//moves last C to C 10
						c_2 <= c_2 + 3'd3; // 5 -> 8
						//returns last t to first col
						address_a[2] <= 8'd64; // T 00   
					end else begin 
						//moves C back to first value of given row
						c_2 <= c_2 - 4'd5; //5 -> 0
						//Moves t to next col
						address_a[2] <= address_a[2] - 6'd39; //first element of next col
					end

					state <= S_MS2_CS_CC1;
				end
				S_MS2_CS_CC1: begin 
					t <= t + MUL[0] + MUL[1] + MUL[2];

					//C addressing all depends on which branch c_2 took last but its always the same relative to it so the calcs are the same
					c_0 <= c_2 + 2'd1;
					c_1 <= c_2 + 2'd2;
					c_2 <= c_2 + 3'd3;

					//T addressing likewise depends on which branch address a [2] took
					address_a[1] <= address_a[2] + 4'd8;
					address_b[1] <= address_a[2] + 5'd16;
					address_a[2] <= address_a[2] + 6'd24;

					state <= S_MS2_CS_CC2;
				end
				S_MS2_CS_CC2: begin 
					t <= MUL[2];

					//first S done write to dpram 0
					write_enable_a[0] <= 1'd1;
					write_data_a[0] <= t + MUL[0] + MUL[1];
					row_count <= row_count + 1'd1;
					if(first_flag) begin 
						address_a[0] <= address_a[0] + 1'd1;
					end else begin 
						first_flag <= 1'd1; // only dont increment on the first cycle, making address (64+) 0 1 2 3 4 5 6 7 etc.
					end
					

					//C addressing
					c_0 <= c_0 + 3'd3; 
					c_1 <= c_1 + 3'd3;
					c_2 <= c_2 + 3'd3;

					//T addressing
					address_a[1] <= address_a[1] + 6'd24;
					address_b[1] <= address_b[1] + 6'd24;
					address_a[2] <= address_a[2] + 6'd24;

					state <= S_MS2_CS_CC3;
				end
				S_MS2_CS_CC3: begin //64th bits will always be requested here, implement LO logic
					t <=  t + MUL[0] + MUL[1] + MUL[2];
					
					write_enable_a[0] <= 1'd0;

					//C addressing
					c_0 <= c_0 + 3'd3;

					//T addressing
					address_a[1] <= address_a[1] + 6'd24;

					if(row_count == 4'd8) begin // if end of row move to next row (changes both C and T addressing)
						row_count <= 1'd0;
						//moves C1 and C2 to C 10 and 11
						c_1 <= c_1 + 3'd3; // 5 -> 8
						c_2 <= c_2 + 3'd3; // 6 -> 9
						
						//returns last t to first col
						address_b[1] <= 8'd64; // T 00
						address_a[2] <= 8'd72; // T 10
					end else begin 
						//moves C back to first value of given row
						c_1 <= c_1 - 4'd5; //5 -> 0
						c_2 <= c_2 - 4'd5; // 6 -> 1
						//Moves t to next col
						address_b[1] <= address_b[1] - 6'd39; //first element of next col
						address_a[2] <= address_a[2] - 6'd39; //second element of next col
					end

					state <= S_MS2_CS_CC4;
				end
				S_MS2_CS_CC4: begin 
					t <= t + MUL[0] + MUL[1] + MUL[2];

					//C addressing all depends on which branch c_2 took last but its always the same relative to it so the calcs are the same
					c_0 <= c_2 + 2'd1;
					c_1 <= c_2 + 2'd2;
					c_2 <= c_2 + 3'd3;

					//T addressing likewise depends on which branch address a [2] took
					address_a[1] <= address_a[2] + 4'd8;
					address_b[1] <= address_a[2] + 5'd16;
					address_a[2] <= address_a[2] + 6'd24;

					state <= S_MS2_CS_CC5;
				end
				S_MS2_CS_CC5: begin 
					t <= MUL[1] + MUL[2];

					//first S done write to dpram 0
					write_enable_a[0] <= 1'd1;
					write_data_a[0] <= t + MUL[0];
					address_a[0] <= address_a[0] + 1'd1;
					row_count <= row_count + 1'd1;
					

					//C addressing
					c_0 <= c_0 + 3'd3; 
					c_1 <= c_1 + 3'd3;
					c_2 <= c_2 + 3'd3;

					//T addressing
					address_a[1] <= address_a[1] + 6'd24;
					address_b[1] <= address_b[1] + 6'd24;
					address_a[2] <= address_a[2] + 6'd24;

					state <= S_MS2_CS_CC6;
				end
				S_MS2_CS_CC6: begin 
					t <= t + MUL[0] + MUL[1] + MUL[2];

					write_enable_a[0] <= 1'd0;

					//C & T addressing
					if(row_count == 4'd8) begin // if end of row move to next row (changes both C and T addressing)
						row_count <= 1'd0;
						//moves C1 and C2 to C 10 and 11
						c_0 <= c_0 + 3'd3; // 5 -> 8
						c_1 <= c_1 + 3'd3; // 6 -> 9
						c_2 <= c_2 + 3'd3; // 7 -> 10
						
						//returns last t to first col
						address_a[1] <= 8'd64; // T 00
						address_b[1] <= 8'd72; // T 10
						address_a[2] <= 8'd80; // T 20
					end else begin 
						//moves C back to first value of given row
						c_0 <= c_0 - 4'd5; //5 -> 0
						c_1 <= c_1 - 4'd5; //6 -> 1
						c_2 <= c_2 - 4'd5; // 7 -> 2

						//Moves t to next col
						address_a[1] <= address_a[1] - 6'd39; //first element of next col
						address_b[1] <= address_b[1] - 6'd39; //second element of next col
						address_a[2] <= address_a[2] - 6'd39; //third element of next col
					end
					state <= S_MS2_CS_CC7;
				end
				S_MS2_CS_CC7: begin 
					//S finished calculating, nothing to accumulate
					t <= 1'd0;

					// S done write to dpram 0
					write_enable_a[0] <= 1'd1;
					write_data_a[0] <= t + MUL[0] + MUL[1] + MUL[2];
					address_a[0] <= address_a[0] + 1'd1;
					row_count <= row_count + 1'd1;
					

					//C addressing
					c_0 <= c_0 + 3'd3; 
					c_1 <= c_1 + 3'd3;
					c_2 <= c_2 + 3'd3;

					//T addressing
					address_a[1] <= address_a[1] + 6'd24;
					address_b[1] <= address_b[1] + 6'd24;
					address_a[2] <= address_a[2] + 6'd24;

					//LO logic (might not work idk)
					if(address_a[0] == 7'd125) begin
						state <= S_MS2_CS_LO0;
					end else begin
						state <= S_MS2_CS_CC0;
					end
				end
				S_MS2_CS_LO0: begin //essentially CC0 but without the third request / end of row handling
					write_enable_a[0] <= 1'd0;
					// S accumulation
					t <= MUL[0] + MUL[1] + MUL[2];

					//C addressing
					c_0 <= c_0 + 3'd3; 
					c_1 <= c_1 + 3'd3;
					
					//T addressing
					address_a[1] <= address_a[1] + 6'd24;
					address_b[1] <= address_b[1] + 6'd24;
					
					//doesn't matter, not needed
					c_2 <= 1'd0;
					address_a[2] <= 1'd0;
					
					state <= S_MS2_CS_LO1;
				end
				S_MS2_CS_LO1: begin  //CC1 without any requests
					t <= t + MUL[0] + MUL[1] + MUL[2];

					c_0 <= 1'd0;
					c_1 <= 1'd0;
					c_2 <= 1'd0;
					address_a[1] <= 1'd0;
					address_b[1] <= 1'd0;
					address_a[2] <= 1'd0;



					state <= S_MS2_CS_LO2;
				end
				S_MS2_CS_LO2: begin //CC2 without any requests
					
					//first S done write to dpram 0
					write_enable_a[0] <= 1'd1;
					write_data_a[0] <= t + MUL[0] + MUL[1];
					row_count <= row_count + 1'd1;
					address_a[0] <= address_a[0] + 1'd1; //127


					state <= S_MS2_WS_IDLE0;
				end
				/**
				S_MS2_CS_S0: begin
					t <= t + MUL[0] + MUL[1]; //re using t reg since not utilized after CT states

					//incrementing T and Ct
					address_a[1] <= address_a[1] + 5'd16;
					address_b[1] <= address_b[1] + 5'd16;
					c_0 <= c_0 + 2'd2;
					c_1 <= c_1 + 2'd2;
					SRAM_we_n <= 1'b1;
					col_count <= col_count + 2'd2;
					
					if(col_count == 3'd6)begin
						col_count <= 1'b0;
						address_a[1] <= address_a[1] - 6'd47;
						address_b[1] <= address_b[1] - 6'd47;
						c_0 <= c_0 - 4'd6;
						c_1 <= c_1 - 4'd6;
						state <= S_MS2_WS_S0;
						//t <= (t >>> 5'd16);
						row_count <= row_count + 1'd1;
						if(row_count >= 6'd7) begin 
							address_a[1] <= 8'd64;
							address_b[1] <= 8'd72;
							c_0 <= c_0 + 4'd10;
							c_1 <= c_1 + 4'd10;
						end
					end
				end
				*/
				S_MS2_WS_IDLE0: begin 
					write_enable_a[0] <= 1'd0;
					//S00
					address_b[0] <= 7'd64;
					SRAM_address <= YUV_offset >>> 1'd1; // block offset, starts at 0, increases each block the appropriate amount, divide by 2 to get the appropriate address as there are 2 elements stored per location in post idct but not pre idct
					first_flag <=  1'd0;
					col_count <= 1'd0;
					state <= S_MS2_WS_IDLE1;
				end
				S_MS2_WS_IDLE1: begin 
					address_b[0] <= address_b[0] + 1'd1; //S 01

					state <= S_MS2_WS_CC0;
				end
				S_MS2_WS_CC0: begin 
					address_b[0] <= address_b[0] + 1'd1; //S 02 03 04 etc
					
					S_reg <= read_data_b[0] >>> 6'd16;

					//clipping logic
					if(read_data_b[0][30:24])begin 
						S_reg <= 8'hFF;
					end
					if(read_data_b[0][31] == 1'd1) begin 
						S_reg <= 8'd0;
					end
					
					
					SRAM_we_n <= 1'd1;

					
					
					if(first_flag) begin
						col_count <= col_count + 1'd1;
						if(col_count == 2'd3) begin 
							col_count <= 1'd0;
							if(SRAM_address < 18'd38400)begin //Y blocks
								SRAM_address <= SRAM_address + 9'd157;
							end else begin //UV blocks
								SRAM_address <= SRAM_address + 8'd77;
							end
						end else begin
							SRAM_address <= SRAM_address + 1'd1;
						end
					end else begin 
						first_flag <= 1'd1;	
					end
					state <= S_MS2_WS_CC1;
				end
				S_MS2_WS_CC1: begin 
					address_b[0] <= address_b[0] + 1'd1;
					
					SRAM_write_data <= {S_reg[7:0], read_data_b[0][23:16]};

					//clipping logic
					if(read_data_b[0][30:24])begin 
						SRAM_write_data <= {S_reg[7:0], 8'hFF};
					end
					if(read_data_b[0][31] == 1'd1) begin 
						SRAM_write_data <= {S_reg[7:0], 8'd0};
					end
					
					
					SRAM_we_n <= 1'd0;


					if(address_b[0] == 8'd126) begin
						state <= S_MS2_WS_LO0;
						block_count <= block_count + 1'd1;
					end else begin
						state <= S_MS2_WS_CC0;
					end
				end
				S_MS2_WS_LO0: begin 
					S_reg <= read_data_b[0] >>> 6'd16;
					SRAM_we_n <= 1'd1;
					SRAM_address <= SRAM_address + 1'd1;
					state <= S_MS2_WS_LO1;
				end
				S_MS2_WS_LO1: begin 
					SRAM_write_data <= {S_reg[7:0], read_data_b[0][23:16]};
					SRAM_we_n <= 1'd0;

					if(SRAM_address < 18'd38400)begin //if in y
						if(block_count == 6'd40)begin //if end of row of blocks in y
							YUV_offset <= (SRAM_address <<< 1) + 2'd2;
							block_count <= 1'd0;
						end else begin //if not at end of blocks in y
							YUV_offset <= YUV_offset + 4'd8;
						end
					end else begin //if in u or v 
						if(block_count == 6'd20) begin //if at end of row of blocks in u or v
							YUV_offset <= (SRAM_address <<< 1) + 2'd2;
							block_count <= 1'd0;
						end else begin
							YUV_offset <= YUV_offset + 4'd8;
						end
					end

					state <= S_MS2_IDLE;
				end
				/*
				S_MS2_WS_S0: begin 
					if(ws_flag) begin 
						SRAM_we_n <= 1'd0;
						SRAM_write_data <= {S_reg[7:0], t[23:16]};
						t <= 1'd0;

						ws_flag <= 1'd0;	
					end else begin 
						/*
						if(first_flag) begin
							SRAM_address <= SRAM_address + 1'd1;
						end else begin
							first_flag <= ~first_flag;
						end
						
						
						SRAM_we_n <= 1'd1;
						S_reg <= t>>>6'd16;
						t <= 1'd0;
						//end of row handling
						if(row_count >= 6'd8)begin //last S value in row generated
							row_count <= 1'd0;
							if(SRAM_address < 18'd38400)begin //Y blocks
								SRAM_address <= SRAM_address + 9'd157;
							end else begin //UV blocks
								SRAM_address <= SRAM_address + 8'd77;
							end
						end

						ws_flag <= 1'd1;	
					end
					state <= S_MS2_CS_S0;
					if(SRAM_address-YUV_offset == 319) begin
						state <= S_MS2_IDLE;
						block_count <= block_count + 1'd1;
						if(SRAM_address < 18'd38400)begin //if in y
							if(block_count == 6'd39)begin //if end of row of blocks in y
								YUV_offset <= SRAM_address + 1'd1;
							end else begin //if not at end of blocks in y
								YUV_offset <= YUV_offset + 4'd8;
							end
						end else begin //if in u or v 
							if(block_count == 6'd19) begin //if at end of row of blocks in u or v
								YUV_offset <= SRAM_address + 1'd1;
							end else begin
								YUV_offset <= YUV_offset + 4'd8;
							end
						end
					end
				end
				*/
				default: state <= S_MS2_IDLE;
			endcase
		end
	end
	//retrofit after moving C and C^t from DPRAM so as to not break the code
	always_ff@(posedge Clock, negedge resetn) begin 
		if(resetn == 1'b0) begin 
			c0_delay <= 1'd0;
			c1_delay <= 1'd0;
			c2_delay <= 1'd0;
		end else begin
			c0_delay <= read_c0;
			c1_delay <= read_c1;
			c2_delay <= read_c2;
		end
	end

	assign MUL[0] = OP1[0]*OP2[0];
	assign MUL[1] = OP1[1]*OP2[1];
	assign MUL[2] = OP1[2]*OP2[2];

	always_comb begin 
		if(SRAM_address == 18'd76799) begin
			finished <= 1'd1;
		end else begin 
			finished <= 1'd0;
		end
	end

	always_comb begin
		case(state)
			S_MS2_CT_S0: begin
				OP1[0] = $signed(c0_delay);
				OP2[0] = $signed(read_data_a[0][31:16]); //S'0
				OP1[1] = $signed(c1_delay);
				OP2[1] = $signed(read_data_a[0][15:0]); //S'1
				OP2[2] = 1'd0;
				OP1[2] = 1'd0;
			end
			S_MS2_CT_S1: begin
				OP1[0] = $signed(c0_delay);
				OP2[0] = $signed(read_data_a[0][31:16]); //S'0
				OP1[1] = $signed(c1_delay);
				OP2[1] = $signed(read_data_a[0][15:0]); //S'1
				OP2[2] = 1'd0;
				OP1[2] = 1'd0;
			end
			S_MS2_CT_S2: begin
				OP1[0] = $signed(c0_delay);
				OP2[0] = $signed(read_data_a[0][31:16]); //S'0
				OP1[1] = $signed(c1_delay);
				OP2[1] = $signed(read_data_a[0][15:0]); //S'1
				OP2[2] = 1'd0;
				OP1[2] = 1'd0;
			end
			S_MS2_CT_S3: begin
				OP1[0] = $signed(c0_delay);
				OP2[0] = $signed(read_data_a[0][31:16]); //S'0
				OP1[1] = $signed(c1_delay);
				OP2[1] = $signed(read_data_a[0][15:0]); //S'1
				OP2[2] = 1'd0;
				OP1[2] = 1'd0;
			end
			S_MS2_CS_CC0:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_CC1:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_CC2:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_CC3:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_CC4:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_CC5:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_CC6:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_CC7:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_LO0:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_LO1:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			S_MS2_CS_LO2:begin
				OP1[0] = $signed(c0_delay);
				OP1[1] = $signed(c1_delay);
				OP1[2] = $signed(c2_delay);
				OP2[0] = $signed(read_data_a[1]);
				OP2[1] = $signed(read_data_b[1]);
				OP2[2] = $signed(read_data_a[2]);
			end
			default: begin
				OP1[0] = 1'd0;
				OP1[1] = 1'd0;
				OP1[2] = 1'd0;
				OP2[0] = 1'd0;
				OP2[1] = 1'd0;
				OP2[2] = 1'd0;
			end
		endcase
	end


	always_comb begin 
		case(c_0)
			0: read_c0 <= 1448;
			1: read_c0 <= 1448;
			2: read_c0 <= 1448;
			3: read_c0 <=  1448;
			4:   read_c0 <=1448;
			5:   read_c0 <=1448;
			6:   read_c0 <=1448;
			7:   read_c0 <=1448;

			8:   read_c0 <=2008;
			9:   read_c0 <=1702;
			10:   read_c0 <=1137;
			11:   read_c0 <=399;
			12:   read_c0 <=-399;
			13:   read_c0 <=-1137;
			14:   read_c0 <=-1702;
			15:   read_c0 <=-2008;

			16:   read_c0 <=1892;
			17:   read_c0 <=783;
			18:   read_c0 <=-783;
			19:   read_c0 <=-1892;
			20:   read_c0 <=-1892;
			21:   read_c0 <=-783;
			22:   read_c0 <=783;
			23:   read_c0 <=1892;

			24:   read_c0 <=1702;
			25:   read_c0 <=-399;
			26:   read_c0 <=-2008;
			27:   read_c0 <=-1137;
			28:   read_c0 <=1137;
			29:   read_c0 <=2008;
			30:   read_c0 <=399;
			31:   read_c0 <=-1702;

			32:   read_c0 <=1448;
			33:   read_c0 <=-1448;
			34:   read_c0 <=-1448;
			35:   read_c0 <=1448;
			36:   read_c0 <=1448;
			37:   read_c0 <=-1448;
			38:   read_c0 <=-1448;
			39:   read_c0 <=1448;

			40:   read_c0 <=1137;
			41:   read_c0 <=-2008;
			42:   read_c0 <=399;
			43:   read_c0 <=1702;
			44:   read_c0 <=-1702;
			45:   read_c0 <=-399;
			46:   read_c0 <=2008;
			47:   read_c0 <=-1137;

			48:   read_c0 <=783;
			49:   read_c0 <=-1892;
			50:   read_c0 <=1892;
			51:   read_c0 <=-783;
			52:   read_c0 <=-783;
			53:   read_c0 <=1892;
			54:   read_c0 <=-1892;
			55:   read_c0 <=783;

			56:   read_c0 <=399;
			57:   read_c0 <=-1137;
			58:   read_c0 <=1702;
			59:   read_c0 <=-2008;
			60:   read_c0 <=2008;
			61:   read_c0 <=-1702;
			62:   read_c0 <=1137;
			63:   read_c0 <=-399;


			64:   read_c0 <=1448;
			65:   read_c0 <=2008;
			66:   read_c0 <=1892;
			67:   read_c0 <=1702;
			68:   read_c0 <=1448;
			69:   read_c0 <=1137;
			70:   read_c0 <=783;
			71:   read_c0 <=399;

			72:   read_c0 <=1448;
			73:   read_c0 <=1702;
			74:   read_c0 <=783;
			75:   read_c0 <=-399;
			76:   read_c0 <=-1448;
			77:   read_c0 <=-2008;
			78:   read_c0 <=-1892;
			79:   read_c0 <=-1137;

			80:   read_c0 <=1448;
			81:   read_c0 <=1137;
			82:   read_c0 <=-783;
			83:   read_c0 <=-2008;
			84:   read_c0 <=-1448;
			85:   read_c0 <=399;
			86:   read_c0 <=1892;
			87:   read_c0 <=1702;

			88:   read_c0 <=1448;
			89:   read_c0 <=399;
			90:   read_c0 <=-1892;
			91:   read_c0 <=-1137;
			92:   read_c0 <=1448;
			93:   read_c0 <=1702;
			94:   read_c0 <=-783;
			95:   read_c0 <=-2008;

			96:   read_c0 <=1448;
			97:   read_c0 <=-399;
			98:   read_c0 <=-1892;
			99:   read_c0 <=1137;
			100:   read_c0 <=1448;
			101:   read_c0 <=-1702;
			102:   read_c0 <=-783;
			103:   read_c0 <=2008;

			104:   read_c0 <=1448;
			105:   read_c0 <=-1137;
			106:   read_c0 <=-783;
			107:   read_c0 <=2008;
			108:   read_c0 <=-1448;
			109:   read_c0 <=-399;
			110:   read_c0 <=1892;
			111:   read_c0 <=-1702;

			112:   read_c0 <=1448;
			113:   read_c0 <=-1702;
			114:   read_c0 <=783;
			115:   read_c0 <=399;
			116:   read_c0 <=-1448;
			117:   read_c0 <=2008;
			118:   read_c0 <=-1892;
			119:   read_c0 <=1137;

			120:   read_c0 <=1448;
			121:   read_c0 <=-2008;
			122:   read_c0 <=1892;
			123:   read_c0 <=-1702;
			124:   read_c0 <=1448;
			125:   read_c0 <=-1137;
			126:   read_c0 <=783;
			127:   read_c0 <=-399;
			default: read_c0 <= 1'd0;
		endcase
		case(c_1)
			0: read_c1 <= 1448;
			1: read_c1 <= 1448;
			2: read_c1 <= 1448;
			3: read_c1 <=  1448;
			4:   read_c1 <=1448;
			5:   read_c1 <=1448;
			6:   read_c1 <=1448;
			7:   read_c1 <=1448;

			8:   read_c1 <=2008;
			9:   read_c1 <=1702;
			10:   read_c1 <=1137;
			11:   read_c1 <=399;
			12:   read_c1 <=-399;
			13:   read_c1 <=-1137;
			14:   read_c1 <=-1702;
			15:   read_c1 <=-2008;

			16:   read_c1 <=1892;
			17:   read_c1 <=783;
			18:   read_c1 <=-783;
			19:   read_c1 <=-1892;
			20:   read_c1 <=-1892;
			21:   read_c1 <=-783;
			22:   read_c1 <=783;
			23:   read_c1 <=1892;

			24:   read_c1 <=1702;
			25:   read_c1 <=-399;
			26:   read_c1 <=-2008;
			27:   read_c1 <=-1137;
			28:   read_c1 <=1137;
			29:   read_c1 <=2008;
			30:   read_c1 <=399;
			31:   read_c1 <=-1702;

			32:   read_c1 <=1448;
			33:   read_c1 <=-1448;
			34:   read_c1 <=-1448;
			35:   read_c1 <=1448;
			36:   read_c1 <=1448;
			37:   read_c1 <=-1448;
			38:   read_c1 <=-1448;
			39:   read_c1 <=1448;

			40:   read_c1 <=1137;
			41:   read_c1 <=-2008;
			42:   read_c1 <=399;
			43:   read_c1 <=1702;
			44:   read_c1 <=-1702;
			45:   read_c1 <=-399;
			46:   read_c1 <=2008;
			47:   read_c1 <=-1137;

			48:   read_c1 <=783;
			49:   read_c1 <=-1892;
			50:   read_c1 <=1892;
			51:   read_c1 <=-783;
			52:   read_c1 <=-783;
			53:   read_c1 <=1892;
			54:   read_c1 <=-1892;
			55:   read_c1 <=783;

			56:   read_c1 <=399;
			57:   read_c1 <=-1137;
			58:   read_c1 <=1702;
			59:   read_c1 <=-2008;
			60:   read_c1 <=2008;
			61:   read_c1 <=-1702;
			62:   read_c1 <=1137;
			63:   read_c1 <=-399;


			64:   read_c1 <=1448;
			65:   read_c1 <=2008;
			66:   read_c1 <=1892;
			67:   read_c1 <=1702;
			68:   read_c1 <=1448;
			69:   read_c1 <=1137;
			70:   read_c1 <=783;
			71:   read_c1 <=399;

			72:   read_c1 <=1448;
			73:   read_c1 <=1702;
			74:   read_c1 <=783;
			75:   read_c1 <=-399;
			76:   read_c1 <=-1448;
			77:   read_c1 <=-2008;
			78:   read_c1 <=-1892;
			79:   read_c1 <=-1137;

			80:   read_c1 <=1448;
			81:   read_c1 <=1137;
			82:   read_c1 <=-783;
			83:   read_c1 <=-2008;
			84:   read_c1 <=-1448;
			85:   read_c1 <=399;
			86:   read_c1 <=1892;
			87:   read_c1 <=1702;

			88:   read_c1 <=1448;
			89:   read_c1 <=399;
			90:   read_c1 <=-1892;
			91:   read_c1 <=-1137;
			92:   read_c1 <=1448;
			93:   read_c1 <=1702;
			94:   read_c1 <=-783;
			95:   read_c1 <=-2008;

			96:   read_c1 <=1448;
			97:   read_c1 <=-399;
			98:   read_c1 <=-1892;
			99:   read_c1 <=1137;
			100:   read_c1 <=1448;
			101:   read_c1 <=-1702;
			102:   read_c1 <=-783;
			103:   read_c1 <=2008;

			104:   read_c1 <=1448;
			105:   read_c1 <=-1137;
			106:   read_c1 <=-783;
			107:   read_c1 <=2008;
			108:   read_c1 <=-1448;
			109:   read_c1 <=-399;
			110:   read_c1 <=1892;
			111:   read_c1 <=-1702;

			112:   read_c1 <=1448;
			113:   read_c1 <=-1702;
			114:   read_c1 <=783;
			115:   read_c1 <=399;
			116:   read_c1 <=-1448;
			117:   read_c1 <=2008;
			118:   read_c1 <=-1892;
			119:   read_c1 <=1137;

			120:   read_c1 <=1448;
			121:   read_c1 <=-2008;
			122:   read_c1 <=1892;
			123:   read_c1 <=-1702;
			124:   read_c1 <=1448;
			125:   read_c1 <=-1137;
			126:   read_c1 <=783;
			127:   read_c1 <=-399;
			default: read_c1 <= 1'd0;
		endcase
		case(c_2)
			0:   read_c2 <= 1448;
			1:   read_c2 <= 1448;
			2:   read_c2 <= 1448;
			3:   read_c2 <=  1448;
			4:   read_c2 <=1448;
			5:   read_c2 <=1448;
			6:   read_c2 <=1448;
			7:   read_c2 <=1448;

			8:    read_c2 <=2008;
			9:    read_c2 <=1702;
			10:   read_c2 <=1137;
			11:   read_c2 <=399;
			12:   read_c2 <=-399;
			13:   read_c2 <=-1137;
			14:   read_c2 <=-1702;
			15:   read_c2 <=-2008;

			16:   read_c2 <=1892;
			17:   read_c2 <=783;
			18:   read_c2 <=-783;
			19:   read_c2 <=-1892;
			20:   read_c2 <=-1892;
			21:   read_c2 <=-783;
			22:   read_c2 <=783;
			23:   read_c2 <=1892;

			24:   read_c2 <=1702;
			25:   read_c2 <=-399;
			26:   read_c2 <=-2008;
			27:   read_c2 <=-1137;
			28:   read_c2 <=1137;
			29:   read_c2 <=2008;
			30:   read_c2 <=399;
			31:   read_c2 <=-1702;

			32:   read_c2 <=1448;
			33:   read_c2 <=-1448;
			34:   read_c2 <=-1448;
			35:   read_c2 <=1448;
			36:   read_c2 <=1448;
			37:   read_c2 <=-1448;
			38:   read_c2 <=-1448;
			39:   read_c2 <=1448;

			40:   read_c2 <=1137;
			41:   read_c2 <=-2008;
			42:   read_c2 <=399;
			43:   read_c2 <=1702;
			44:   read_c2 <=-1702;
			45:   read_c2 <=-399;
			46:   read_c2 <=2008;
			47:   read_c2 <=-1137;

			48:   read_c2 <=783;
			49:   read_c2 <=-1892;
			50:   read_c2 <=1892;
			51:   read_c2 <=-783;
			52:   read_c2 <=-783;
			53:   read_c2 <=1892;
			54:   read_c2 <=-1892;
			55:   read_c2 <=783;

			56:   read_c2 <=399;
			57:   read_c2 <=-1137;
			58:   read_c2 <=1702;
			59:   read_c2 <=-2008;
			60:   read_c2 <=2008;
			61:   read_c2 <=-1702;
			62:   read_c2 <=1137;
			63:   read_c2 <=-399;


			64:   read_c2 <=1448;
			65:   read_c2 <=2008;
			66:   read_c2 <=1892;
			67:   read_c2 <=1702;
			68:   read_c2 <=1448;
			69:   read_c2 <=1137;
			70:   read_c2 <=783;
			71:   read_c2 <=399;

			72:   read_c2 <=1448;
			73:   read_c2 <=1702;
			74:   read_c2 <=783;
			75:   read_c2 <=-399;
			76:   read_c2 <=-1448;
			77:   read_c2 <=-2008;
			78:   read_c2 <=-1892;
			79:   read_c2 <=-1137;

			80:   read_c2 <=1448;
			81:   read_c2 <=1137;
			82:   read_c2 <=-783;
			83:   read_c2 <=-2008;
			84:   read_c2 <=-1448;
			85:   read_c2 <=399;
			86:   read_c2 <=1892;
			87:   read_c2 <=1702;

			88:   read_c2 <=1448;
			89:   read_c2 <=399;
			90:   read_c2 <=-1892;
			91:   read_c2 <=-1137;
			92:   read_c2 <=1448;
			93:   read_c2 <=1702;
			94:   read_c2 <=-783;
			95:   read_c2 <=-2008;

			96:   read_c2 <=1448;
			97:   read_c2 <=-399;
			98:   read_c2 <=-1892;
			99:   read_c2 <=1137;
			100:   read_c2 <=1448;
			101:   read_c2 <=-1702;
			102:   read_c2 <=-783;
			103:   read_c2 <=2008;

			104:   read_c2 <=1448;
			105:   read_c2 <=-1137;
			106:   read_c2 <=-783;
			107:   read_c2 <=2008;
			108:   read_c2 <=-1448;
			109:   read_c2 <=-399;
			110:   read_c2 <=1892;
			111:   read_c2 <=-1702;

			112:   read_c2 <=1448;
			113:   read_c2 <=-1702;
			114:   read_c2 <=783;
			115:   read_c2 <=399;
			116:   read_c2 <=-1448;
			117:   read_c2 <=2008;
			118:   read_c2 <=-1892;
			119:   read_c2 <=1137;

			120:   read_c2 <=1448;
			121:   read_c2 <=-2008;
			122:   read_c2 <=1892;
			123:   read_c2 <=-1702;
			124:   read_c2 <=1448;
			125:   read_c2 <=-1137;
			126:   read_c2 <=783;
			127:   read_c2 <=-399;
			default: read_c2 <= 1'd0;
		endcase
	end



endmodule

/** handling for block row end not needed atp
							if(block_count == 6'd39 && SRAM_address > 18'd76800 && SRAM_address < 18'd153600)begin //row of blocks end for y
								SRAM_address <= SRAM_address + 1'b1;
							end else begin
							if(block_count == 6'd19 && (SRAM_address < 18'd76800 || SRAM_address > 18'd153600)) begin //row of blocked
								SRAM_address <= SRAM_address + 1'b1;
							end else begin
							if(SRAM_address > 18'd76800 && SRAM_address < 18'd153600)begin
								SRAM_address <= SRAM_address - 12'd2239;
							end else begin
								SRAM_address <= SRAM_address - 12'd1119;
							end
							end
							end
							*/
