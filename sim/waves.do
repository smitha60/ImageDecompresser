# activate waveform simulation

view wave

# format signal names in waveform

configure wave -signalnamewidth 1
configure wave -timeline 0
configure wave -timelineunits us

# add signals to waveform

add wave -divider -height 20 {Top-level signals}
add wave -bin UUT/CLOCK_50_I
add wave -bin UUT/resetn
add wave UUT/top_state
add wave -uns UUT/UART_timer

add wave -divider -height 20 {MS2 SIGNALS}
add wave UUT/MS2_unit/state
add wave -dec UUT/MS2_unit/t
add wave -dec UUT/MS2_unit/S_reg
add wave -dec UUT/MS2_unit/c0_delay
add wave -dec UUT/MS2_unit/c1_delay
add wave -dec UUT/MS2_unit/c2_delay
add wave -uns UUT/MS2_unit/c_0
add wave -uns UUT/MS2_unit/c_1
add wave -uns UUT/MS2_unit/c_2
add wave -dec UUT/MS2_unit/OP1
add wave -dec UUT/MS2_unit/OP2
add wave -dec UUT/MS2_unit/col_count
add wave -uns UUT/MS2_unit/row_count
add wave -dec UUT/MS2_unit/read_data_a
add wave -dec UUT/MS2_unit/read_data_b
add wave -dec UUT/MS2_unit/write_data_a
add wave -dec UUT/MS2_unit/write_data_b
add wave -uns UUT/MS2_unit/address_a
add wave -uns UUT/MS2_unit/address_b
add wave -bin UUT/MS2_unit/write_enable_a
add wave -bin UUT/MS2_unit/write_enable_b
add wave -dec UUT/MS2_unit/YUV_offset
add wave -uns UUT/MS2_unit/block_count

add wave -divider -height 10 {SRAM signals}
add wave -uns UUT/SRAM_address
add wave -hex UUT/SRAM_write_data
add wave -bin UUT/SRAM_we_n
add wave -hex UUT/SRAM_read_data
add wave -dec UUT/SRAM_read_data

add wave -divider -height 10 {VGA signals}
add wave -bin UUT/VGA_unit/VGA_HSYNC_O
add wave -bin UUT/VGA_unit/VGA_VSYNC_O
add wave -uns UUT/VGA_unit/pixel_X_pos
add wave -uns UUT/VGA_unit/pixel_Y_pos
add wave -hex UUT/VGA_unit/VGA_red
add wave -hex UUT/VGA_unit/VGA_green
add wave -hex UUT/VGA_unit/VGA_blue
