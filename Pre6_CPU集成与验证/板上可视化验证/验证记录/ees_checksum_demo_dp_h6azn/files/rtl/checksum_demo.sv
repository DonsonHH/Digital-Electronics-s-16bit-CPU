`timescale 1ns/1ps
module checksum_demo #(parameter RELEASE_BITS=21,DEBOUNCE_BITS=18,SLOT_CYCLES=100000,
    parameter [63:0] BUILD_ID=64'h43484b4453500001)(
    input wire clk,reset_btn_n,debug_reset,
    input wire [7:0] sw,
    output wire [7:0] led,seg_lo,seg_hi,digit_en,
    output wire [255:0] state_probe, output wire [159:0] perf_probe,
    output wire [63:0] check_probe, output wire [31:0] display_probe
);
    wire [127:0] event_probe;
    wire [7:0] legacy_led;
    wire rst,done,passed,stall_seen,redirect_seen;
    wire [15:0] errors;
    wire [7:0] first_error;
    wire [3:0] page;
    // Unmodified reviewed application, core, memories and counters.
    ees331_application #(.IM_INIT_FILE("dut_im.mem"),.DM_INIT_FILE("dut_dm.mem"),
        .RELEASE_BITS(RELEASE_BITS),.BUILD_ID(BUILD_ID)) application_i(
        .clk(clk),.reset_btn_n(reset_btn_n),.debug_reset(debug_reset),
        .state_probe(state_probe),.perf_probe(perf_probe),.event_probe(event_probe),
        .core_reset(rst),.led(legacy_led));
    checksum_checker checker_i(.clk(clk),.rst(rst),.state_probe(state_probe),
        .perf_probe(perf_probe),.event_probe(event_probe),.done(done),.passed(passed),
        .errors(errors),.first_error_cycle(first_error),.stall_seen(stall_seen),.redirect_seen(redirect_seen));
    checksum_display #(.DEBOUNCE_BITS(DEBOUNCE_BITS)) display_i(.clk(clk),.sw(sw),
        .state_probe(state_probe),.perf_probe(perf_probe),.errors(errors),
        .first_error_cycle(first_error),.digits(display_probe),.selected_page(page));
    ees331_sevenseg #(.SLOT_CYCLES(SLOT_CYCLES)) scan_i(.clk(clk),.digits(display_probe),
        .seg_lo(seg_lo),.seg_hi(seg_hi),.digit_en(digit_en));
    // New demonstration mapping (not the historical stop-reason LED mapping).
    assign led={state_probe[89],redirect_seen,stall_seen,(|errors),passed,
                state_probe[88],(!rst&&!state_probe[88]&&!state_probe[89]),legacy_led[0]};
    assign check_probe={16'hd601,8'd0,first_error,errors,4'd0,page,3'd0,rst,redirect_seen,stall_seen,passed,done};
endmodule

module checksum_demo_top(input wire clk100,reset_btn_n,input wire [7:0] sw,
    output wire [7:0] led,seg_lo,seg_hi,digit_en);
    wire clk;BUFG clock_buffer(.I(clk100),.O(clk));
    wire [255:0] state_probe;wire [159:0] perf_probe;wire [63:0] check_probe;
    wire [31:0] display_probe;wire debug_reset;
    checksum_demo demo_i(.clk(clk),.reset_btn_n(reset_btn_n),.debug_reset(debug_reset),.sw(sw),
        .led(led),.seg_lo(seg_lo),.seg_hi(seg_hi),.digit_en(digit_en),
        .state_probe(state_probe),.perf_probe(perf_probe),.check_probe(check_probe),.display_probe(display_probe));
    // INIT=0: power-on and S1 restart work with no computer/VIO command.
    demo_vio debug_i(.clk(clk),.probe_in0(state_probe),.probe_in1(perf_probe),
        .probe_in2(check_probe),.probe_in3(display_probe),.probe_out0(debug_reset));
endmodule
