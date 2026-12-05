`timescale 1ns/1ps
// Observation wrapper only. ISA, CPU RTL, memory clock cycles and engine remain
// byte-for-byte unchanged. XPMs explicitly transfer the independent measurements.
module frequency_meter #(parameter WINDOW_CYCLES=5000000)(
 input wire ref_clk,cpu_clk,diag_clk,locked,output reg [49:0] measured=0);
 reg [9:0]cpu_div=0,diag_div=0;
 always @(posedge cpu_clk)cpu_div<=cpu_div+1'b1;
 always @(posedge diag_clk)diag_div<=diag_div+1'b1;
 wire cpu_toggle,diag_toggle,locked_ref;
 xpm_cdc_single #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1),.SRC_INPUT_REG(0))
 cpu_counter_cdc(.src_clk(cpu_clk),.src_in(cpu_div[9]),.dest_clk(ref_clk),.dest_out(cpu_toggle));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1),.SRC_INPUT_REG(0))
 diag_counter_cdc(.src_clk(diag_clk),.src_in(diag_div[9]),.dest_clk(ref_clk),.dest_out(diag_toggle));
 xpm_cdc_single #(.DEST_SYNC_FF(3),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1),.SRC_INPUT_REG(0))
 lock_cdc(.src_clk(ref_clk),.src_in(locked),.dest_clk(ref_clk),.dest_out(locked_ref));
 reg cpu_prev=0,diag_prev=0;reg [6:0]warmup=0;
 reg [31:0]gate=0;reg [14:0]cpu_ticks=0,diag_ticks=0;
 reg [49:0]snapshot=0;reg send=0;wire received,new_data;wire [49:0]published;
 wire [15:0]cpu_total={1'b0,cpu_ticks}+(cpu_toggle^cpu_prev);
 wire [15:0]diag_total={1'b0,diag_ticks}+(diag_toggle^diag_prev);
 always @(posedge ref_clk)begin
   cpu_prev<=cpu_toggle;diag_prev<=diag_toggle;
   if(send&&received)send<=0;
   if(!locked_ref)begin warmup<=0;gate<=0;cpu_ticks<=0;diag_ticks<=0;end
   else if(!(&warmup))begin warmup<=warmup+1'b1;gate<=0;cpu_ticks<=0;diag_ticks<=0;end
   else if(gate==WINDOW_CYCLES-1)begin
     if(!send&&!received)begin
       // One synchronized transition of divider bit 9 represents 512 edges.
       snapshot<={cpu_total[14:0],9'b0,diag_total[14:0],9'b0,locked_ref,1'b1};send<=1;
     end
     gate<=0;cpu_ticks<=0;diag_ticks<=0;
   end else begin gate<=gate+1'b1;cpu_ticks<=cpu_total[14:0];diag_ticks<=diag_total[14:0];end
 end
 xpm_cdc_handshake #(.DEST_EXT_HSK(0),.DEST_SYNC_FF(3),.SRC_SYNC_FF(3),.INIT_SYNC_FF(1),.SIM_ASSERT_CHK(1),.WIDTH(50))
 measurement_cdc(.src_clk(ref_clk),.src_in(snapshot),.src_send(send),.src_rcv(received),
   .dest_clk(cpu_clk),.dest_out(published),.dest_req(new_data),.dest_ack(1'b0));
 always @(posedge cpu_clk)if(new_data)measured<=published;
endmodule

module frequency_runtime #(parameter RELEASE_BITS=21,DEBOUNCE_BITS=18,SLOT_CYCLES=100000,WINDOW_CYCLES=5000000)(
 input wire clk,ref_clk,diag_clk,locked,reset_btn_n,input wire [7:0]sw,input wire debug_reset,input wire [8:0]debug_ui,
 output wire [7:0]led,seg_lo,seg_hi,digit_en,output wire [255:0]state_probe,suite_probe,
 output wire [159:0]perf_probe,output wire [63:0]check_probe,output wire [31:0]display_probe,
 output wire [255:0]observed_state,output wire [49:0]frequency_data);
 (* ASYNC_REG="TRUE",SHREG_EXTRACT="NO" *)reg [2:0]ready=0;
 always @(posedge clk or negedge locked)if(!locked)ready<=0;else ready<={ready[1:0],1'b1};
 teacher_board_logic #(.RELEASE_BITS(RELEASE_BITS),.DEBOUNCE_BITS(DEBOUNCE_BITS),.SLOT_CYCLES(SLOT_CYCLES))
 logic_i(.clk(clk),.reset_btn_n(reset_btn_n),.sw(sw),.debug_reset(debug_reset|!ready[2]),.debug_ui(debug_ui),
   .led(led),.seg_lo(seg_lo),.seg_hi(seg_hi),.digit_en(digit_en),.state_probe(state_probe),.suite_probe(suite_probe),
   .perf_probe(perf_probe),.check_probe(check_probe),.display_probe(display_probe));
 frequency_meter #(.WINDOW_CYCLES(WINDOW_CYCLES)) meter_i(.ref_clk(ref_clk),.cpu_clk(clk),.diag_clk(diag_clk),.locked(locked),.measured(frequency_data));
 // Unused VIO-observation padding only. The actual state seen by the golden
 // cycle checker is unmodified; its original 50 zero bits remain zero there.
 assign observed_state={state_probe[255:192],frequency_data,state_probe[141:0]};
endmodule

module teacher_validation_top(input wire clk100,reset_btn_n,input wire [7:0]sw,
 output wire [7:0]led,seg_lo,seg_hi,digit_en);
 wire ref_clk;BUFG clock_buffer(.I(clk100),.O(ref_clk));
 wire clk,diag_clk,locked;
 board_clocks_wrapper clocks_i(.ref_clk(ref_clk),.cpu_clk(clk),.diag_clk(diag_clk),.reset(1'b0),.locked(locked));
 wire [255:0]state_probe,suite_probe,observed_state;wire [159:0]perf_probe;wire [63:0]check_probe;wire [31:0]display_probe;
 wire debug_reset;wire [8:0]debug_ui;wire [49:0]frequency_data;
 frequency_runtime runtime_i(.*);
 teacher_vio debug_i(.clk(clk),.probe_in0(observed_state),.probe_in1(perf_probe),.probe_in2(check_probe),
   .probe_in3(display_probe),.probe_in4(suite_probe),.probe_out0(debug_reset),.probe_out1(debug_ui));
endmodule
