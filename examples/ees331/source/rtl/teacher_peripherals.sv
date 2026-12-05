`timescale 1ns/1ps
module teacher_display #(parameter DEBOUNCE_BITS=18)(input wire clk,input wire [7:0] sw,
    input wire [255:0]state_probe,input wire [159:0]perf_probe,input wire [7:0]case_number,
    input wire [15:0]errors,first_error,coverage,input wire [6:0]passed_count,total_count,
    output reg [31:0]digits=0);
    reg [3:0]candidate=0,page=0;reg [DEBOUNCE_BITS-1:0]stable=0;
    always @(posedge clk)begin
        if(candidate!=sw[3:0])begin candidate<=sw[3:0];stable<=0;end
        else if(!(&stable))stable<=stable+1'b1;else page<=candidate;
    end
    reg [31:0]value;reg decimal_mode;
    always @* begin
        value=0;decimal_mode=0;
        case(page)
            0:value={16'd0,errors};
            1:value={16'd0,state_probe[15:0]};2:value={16'd0,state_probe[31:16]};
            3:value={16'd0,state_probe[47:32]};4:value={16'd0,state_probe[63:48]};
            5:begin value=perf_probe[31:0];decimal_mode=1;end
            6:begin value=perf_probe[63:32];decimal_mode=1;end
            7:begin value=perf_probe[95:64];decimal_mode=1;end
            8:begin value=perf_probe[127:96];decimal_mode=1;end
            9:begin value=perf_probe[159:128];decimal_mode=1;end
            10:value={16'd0,state_probe[82:67]};11:value={29'd0,state_probe[66:64]};
            12:begin value={16'd0,first_error};decimal_mode=1;end
            13:begin value={25'd0,passed_count};decimal_mode=1;end
            14:begin value={25'd0,total_count};decimal_mode=1;end
            15:value={16'd0,coverage};
        endcase
    end
    reg [4:0]bit_count=0;reg [15:0]binary_shift=0,bcd=0,hex_q=0,adjusted;
    reg [3:0]page_q=0;reg [7:0]case_q=0;reg decimal_q=0,overflow_q=0;
    always @* begin
        adjusted=bcd;
        for(integer i=0;i<4;i=i+1)if(adjusted[i*4+:4]>=5)adjusted[i*4+:4]=adjusted[i*4+:4]+4'd3;
    end
    always @(posedge clk)begin
        if(bit_count==0)begin binary_shift<=value[15:0];bcd<=0;hex_q<=value[15:0];page_q<=page;case_q<=case_number;
            decimal_q<=decimal_mode;overflow_q<=value>9999;bit_count<=1;end
        else if(bit_count<=16)begin bcd<={adjusted[14:0],binary_shift[15]};binary_shift<={binary_shift[14:0],1'b0};bit_count<=bit_count+1'b1;end
        else begin digits<={case_q,4'd0,page_q,(decimal_q?(overflow_q?16'hffff:bcd):hex_q)};bit_count<=0;end
    end
endmodule

module teacher_board_logic #(parameter RELEASE_BITS=21,DEBOUNCE_BITS=18,SLOT_CYCLES=100000)(
    input wire clk,reset_btn_n,input wire [7:0]sw,input wire debug_reset,input wire [8:0]debug_ui,
    output wire [7:0]led,seg_lo,seg_hi,digit_en,
    output wire [255:0]state_probe,suite_probe,output wire [159:0]perf_probe,
    output wire [63:0]check_probe,output wire [31:0]display_probe);
    wire async_request=!reset_btn_n||debug_reset;
    (* ASYNC_REG="TRUE",SHREG_EXTRACT="NO" *)reg [2:0]request_sync=3'b111;
    reg [RELEASE_BITS-1:0]release_count=0;reg harness_reset=1;
    (* ASYNC_REG="TRUE",SHREG_EXTRACT="NO" *)reg [7:0]sw_meta=0,sw_sync=0;
    always @(posedge clk)begin
        request_sync<={request_sync[1:0],async_request};sw_meta<=sw;sw_sync<=sw_meta;
        if(request_sync[2])begin harness_reset<=1;release_count<=0;end
        else if(harness_reset)begin if(&release_count)harness_reset<=0;else release_count<=release_count+1'b1;end
    end
    wire [7:0]effective_sw=debug_ui[8]?debug_ui[7:0]:sw_sync;
    wire [7:0]case_number;wire [15:0]errors,first_error;
    wire [6:0]passed_count,total_count;wire [3:0]config_code;
    teacher_engine engine_i(.clk(clk),.reset(harness_reset),.switches(effective_sw),
        .state_probe(state_probe),.perf_probe(perf_probe),.check_probe(check_probe),.suite_probe(suite_probe),
        .led(led),.case_number(case_number),.error_mask(errors),.first_error_cycle(first_error),
        .passed_count(passed_count),.total_count(total_count),.config_code(config_code));
    teacher_display #(.DEBOUNCE_BITS(DEBOUNCE_BITS)) display_i(.clk(clk),.sw(effective_sw),
        .state_probe(state_probe),.perf_probe(perf_probe),.case_number(case_number),.errors(errors),.first_error(first_error),
        .coverage(suite_probe[143:128]),.passed_count(passed_count),.total_count(total_count),.digits(display_probe));
    ees331_sevenseg #(.SLOT_CYCLES(SLOT_CYCLES)) scan_i(.clk(clk),.digits(display_probe),.seg_lo(seg_lo),.seg_hi(seg_hi),.digit_en(digit_en));
endmodule

module teacher_validation_top_legacy(input wire clk100,reset_btn_n,input wire [7:0]sw,
    output wire [7:0]led,seg_lo,seg_hi,digit_en);
    wire clk;BUFG clock_buffer(.I(clk100),.O(clk));
    wire [255:0]state_probe,suite_probe;wire [159:0]perf_probe;wire [63:0]check_probe;wire [31:0]display_probe;
    wire debug_reset;wire [8:0]debug_ui;
    teacher_board_logic logic_i(.*);
    teacher_vio debug_i(.clk(clk),.probe_in0(state_probe),.probe_in1(perf_probe),.probe_in2(check_probe),
        .probe_in3(display_probe),.probe_in4(suite_probe),.probe_out0(debug_reset),.probe_out1(debug_ui));
endmodule
