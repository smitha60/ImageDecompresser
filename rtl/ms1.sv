`timescale 1ns/100ps
`ifndef DISABLE_DEFAULT_NET
`default_nettype none
`endif

`include "define_state.h"

module ms1(
	input logic Clock,
	input logic resetn,
	input logic Enable,
	output logic finished,
	
	input logic [15:0]SRAM_read_data,
	output logic [17:0]SRAM_address,
	output logic [15:0]SRAM_write_data,
	output logic SRAM_we_n
);

	MS1_state_type state;
	
	logic[17:0] RGB_count;
	logic[17:0] data_count;
	logic[9:0] pixel_count;
	
	logic[7:0]Y_reg[1:0];
	logic[7:0]U_reg[5:0];
	logic[7:0]V_reg[5:0];

	logic[7:0]U_buf;
	logic[7:0]V_buf;
	
	logic[7:0]U_odd;
	logic[7:0]V_odd;
	
	logic[63:0] R_reg;
	logic[63:0] G_reg;
	logic[63:0] B_reg;
	
	logic[7:0] B_buf;
	
	parameter U_ADDR = 18'd38400, V_ADDR = 18'd57600, RGB_ADDR = 18'd146944;
	
	//multipliers
	
	logic [63:0]OP1[2:0];
	logic [63:0]OP2[2:0];
	
	logic [63:0]MUL[2:0];
	
	always_ff@(posedge Clock or negedge resetn) begin
		if(resetn == 1'b0)begin
			SRAM_address <= 18'b0;
			SRAM_write_data <= 16'b0;
			SRAM_we_n <= 1'b1;
			RGB_count <= 18'b0;
			pixel_count <= 10'b0;
			data_count <= 18'b0;
			state <= S_MS1_IDLE;
			finished <= 1'b0;
		end else begin
			case(state)
				S_MS1_IDLE: begin
					finished <= 1'b0;
					if(Enable) begin
						state <= S_MS1_S0;
					end
				end
				S_MS1_S0: begin
					SRAM_we_n <= 1'b1;
					SRAM_address <= U_ADDR + (data_count>>1);
					state <= S_MS1_S1;
				end
				S_MS1_S1: begin
					SRAM_address <= U_ADDR + (data_count>>1)+1'b1;
					state <= S_MS1_S2;
				end
				S_MS1_S2: begin
					SRAM_address <= V_ADDR + (data_count>>1);
					state <= S_MS1_S3;
				end
				S_MS1_S3: begin
					SRAM_address <= V_ADDR + (data_count>>1)+1'b1;
					U_reg[0] <= SRAM_read_data[15:8];
					U_reg[1] <= SRAM_read_data[15:8];
					U_reg[2] <= SRAM_read_data[15:8];
					U_reg[3] <= SRAM_read_data[7:0];

					state <= S_MS1_S4;
				end
				S_MS1_S4: begin
					SRAM_address <= data_count; //y
					U_reg[4] <= SRAM_read_data[15:8];
					U_reg[5] <= SRAM_read_data[7:0];
					state <= S_MS1_S5;
				end
				S_MS1_S5: begin
					V_reg[0] <= SRAM_read_data[15:8];
					V_reg[1] <= SRAM_read_data[15:8];
					V_reg[2] <= SRAM_read_data[15:8];
					V_reg[3] <= SRAM_read_data[7:0];
					
					state <= S_MS1_S6;
				end
				S_MS1_S6: begin
					V_reg[4] <= SRAM_read_data[15:8];
					V_reg[5] <= SRAM_read_data[7:0];
					state <= S_MS1_M0;
				end
				S_MS1_M0: begin
					U_odd <= (MUL[2] - MUL[1] + MUL[0] + 128) >>> 8; // >>>8 equivalent to (int)/256
					Y_reg[1] <= SRAM_read_data[15:8];
					Y_reg[0] <= SRAM_read_data[7:0];
					if(pixel_count > 1'b0) begin
						SRAM_we_n <= 1'b0;
						SRAM_address <= RGB_ADDR + RGB_count;
						RGB_count <= RGB_count + 1'b1; 
						
						SRAM_write_data[15:8] <= G_reg[23:16];
						if(G_reg[62:24]) SRAM_write_data[15:8] <= 8'hFF;
						if(G_reg[63] === 1) SRAM_write_data[15:8] <=8'd0;
					
						SRAM_write_data[7:0] <= B_reg[23:16];
						if(B_reg[62:24]) SRAM_write_data[7:0] <= 8'hFF;
						if(B_reg[63] === 1) SRAM_write_data[7:0] <=8'd0;
					end
					
					state <= S_MS1_M1;
				end
				S_MS1_M1: begin
					V_odd <= (MUL[2] - MUL[1] + MUL[0] + 128) >>> 8;
					SRAM_we_n <= 1'b1;
					SRAM_address <= U_ADDR + (data_count>>1)+2'd2;
					state <= S_MS1_M2;
				end
				S_MS1_M2: begin
					SRAM_we_n <= 1'b1;
					SRAM_address <= V_ADDR + (data_count>>1)+2'd2;
					R_reg <= MUL[0];
					G_reg <= MUL[0]-MUL[1];
					B_reg <= MUL[0]+MUL[2];
					state <= S_MS1_M3;
				end	
				S_MS1_M3: begin
					SRAM_address <= data_count + 1'b1;
					R_reg <= R_reg + MUL[0];
					G_reg <= G_reg - MUL[1];
					state <= S_MS1_M4;
				end
				S_MS1_M4: begin
					SRAM_address <= RGB_ADDR + RGB_count;
					RGB_count <= RGB_count + 1'b1;
					SRAM_we_n <= 1'b0;
					
					SRAM_write_data[15:8] <= R_reg[23:16]; // selecting these bits is equivalent to dividing by req coeff
					if(R_reg[62:24]) SRAM_write_data[15:8] <= 8'hFF;
					if(R_reg[63] === 1) SRAM_write_data[15:8] <=8'd0;
					
					SRAM_write_data[7:0] <= G_reg[23:16]; // selecting these bits is equivalent to dividing by req coeff
					if(G_reg[62:24]) SRAM_write_data[7:0] <= 8'hFF;
					if(G_reg[63] === 1) SRAM_write_data[7:0] <=8'd0;
					
					B_buf <= B_reg[23:16];
					if(B_reg[62:24]) B_buf <= 8'hFF;
					if(B_reg[63] === 1) B_buf <=8'd0;
					
					R_reg <= MUL[0] + MUL[1];
					G_reg <= MUL[0]-MUL[2];
					B_reg <= MUL[0];
					
					U_reg[0] <= U_reg[1];
					U_reg[1] <= U_reg[2];
					U_reg[2] <= U_reg[3];
					U_reg[3] <= U_reg[4];
					U_reg[4] <= U_reg[5];
					
					U_reg[5] <= U_buf;
					if(data_count[0] == 1'b0)begin
						U_reg[5] <= SRAM_read_data[15:8];
						U_buf <= SRAM_read_data[7:0];
					end
					
					if(pixel_count >= 10'd312)begin
						U_reg[5] <= U_reg[5];
					end
					
					state <= S_MS1_M5;
				end
				
				S_MS1_M5: begin
					G_reg <= G_reg - MUL[0];
					B_reg <= B_reg + MUL[1];
					
					
					
					SRAM_we_n <= 1'b0;
					SRAM_address <= RGB_ADDR + RGB_count;
					RGB_count <= RGB_count + 1'b1;
					
					SRAM_write_data[15:8] <= B_buf;
					
					SRAM_write_data[7:0] <= R_reg[23:16]; // selecting these bits is equivalent to dividing by req coeff
					if(R_reg[62:24]) SRAM_write_data[7:0] <= 8'hFF;
					if(R_reg[63] === 1) SRAM_write_data[7:0] <=8'd0;
					
					V_reg[0] <= V_reg[1];
					V_reg[1] <= V_reg[2];
					V_reg[2] <= V_reg[3];
					V_reg[3] <= V_reg[4];
					V_reg[4] <= V_reg[5];
					
					V_reg[5] <= V_buf;
					if(data_count[0] == 1'b0)begin
						V_reg[5] <= SRAM_read_data[15:8];
						V_buf <= SRAM_read_data[7:0];
					end
					
					if(pixel_count >= 10'd312)begin
						V_reg[5] <= V_reg[5];
					end
					
					data_count <= data_count + 1'b1;
					pixel_count <= pixel_count + 2'd2;
					
					state <= S_MS1_M0;
					
					if(pixel_count == 10'd318) begin
						pixel_count <= 0;
						state <= S_MS1_END;
					end
				end
				S_MS1_END: begin
					SRAM_address <= RGB_ADDR + RGB_count;
					RGB_count <= RGB_count + 1'b1;
					SRAM_we_n <= 1'b0;
					
					SRAM_write_data[15:8] <= G_reg[23:16];
					if(G_reg[62:24]) SRAM_write_data[15:8] <= 8'hFF;
					if(G_reg[63] === 1) SRAM_write_data[15:8] <=8'd0;
					
					SRAM_write_data[7:0] <= B_reg[23:16];
					if(B_reg[62:24]) SRAM_write_data[7:0] <= 8'hFF;
					if(B_reg[63] === 1) SRAM_write_data[7:0] <=8'd0;
					
					state <= S_MS1_S0;
					if(data_count == 18'd38400)begin
						state <= S_MS1_IDLE;
						finished <= 1'b1;
					end
				end
				default: state <= S_MS1_IDLE;
			endcase
		end
	end
	
	always_comb begin
		case(state)
			S_MS1_M0: begin
				OP1[0] = U_reg[0] + U_reg[5];
				OP1[1] = U_reg[1] + U_reg[4];
				OP1[2] = U_reg[2] + U_reg[3];
				OP2[0] = 64'd21;
				OP2[1] = 64'd52;
				OP2[2] = 64'd159;
			end
			S_MS1_M1: begin
				OP1[0] = V_reg[0] + V_reg[5];
				OP1[1] = V_reg[1] + V_reg[4];
				OP1[2] = V_reg[2] + V_reg[3];
				OP2[0] = 64'd21;
				OP2[1] = 64'd52;
				OP2[2] = 64'd159;
			end
			S_MS1_M2: begin
				OP1[0] = Y_reg[1] - 8'd16;
				OP1[1] = U_reg[2] - 8'd128;
				OP1[2] = U_reg[2] - 8'd128;
				OP2[0] = 64'd76284;
				OP2[1] = 64'd25624;
				OP2[2] = 64'd132251;
			end
			S_MS1_M3: begin
				OP1[0] = V_reg[2] - 8'd128;
				OP1[1] = V_reg[2] - 8'd128;
				OP1[2] = 64'd0;
				OP2[0] = 64'd104595;
				OP2[1] = 64'd53281;
				OP2[2] = 64'd0;
			end
			S_MS1_M4: begin
				//b buf filled instead of using U_reg for g
				OP1[0] = Y_reg[0] - 8'd16;
				OP1[1] = V_odd-8'd128;
				OP1[2] = V_odd-8'd128;
				OP2[0] = 64'd76284;
				OP2[1] = 64'd104595;
				OP2[2] = 64'd53281;
			end
			S_MS1_M5: begin
				OP1[0] = U_odd-8'd128;
				OP1[1] = U_odd-8'd128;
				OP1[2] = 64'b0;
				OP2[0] = 64'd25624;
				OP2[1] = 64'd132251;
				OP2[2] = 64'b0;
			end
			default: begin
				OP1[0] = 64'b0;
				OP1[1] = 64'b0;
				OP1[2] = 64'b0;
				OP2[0] = 64'b0;
				OP2[1] = 64'b0;
				OP2[2] = 64'b0;
			end
		endcase
		MUL[0] = OP1[0]*OP2[0];
		MUL[1] = OP1[1]*OP2[1];
		MUL[2] = OP1[2]*OP2[2];
	end
	
endmodule
