`timescale 1ns/1ps
// Physical DIP switches are asynchronous; accept only a stable synchronized page.
module checksum_display #(parameter DEBOUNCE_BITS=18)(
    input wire clk, input wire [7:0] sw,
    input wire [255:0] state_probe, input wire [159:0] perf_probe,
    input wire [15:0] errors, input wire [7:0] first_error_cycle,
    output reg [31:0] digits=0, output wire [3:0] selected_page
);
    (* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [7:0] sw_meta=0,sw_sync=0;
    reg [3:0] candidate=0,page=0;
    reg [DEBOUNCE_BITS-1:0] stable=0;
    assign selected_page=page;
    always @(posedge clk) begin
        sw_meta<=sw;sw_sync<=sw_meta;
        if(candidate!=sw_sync[3:0])begin candidate<=sw_sync[3:0];stable<=0;end
        else if(!(&stable))stable<=stable+1'b1;
        else page<=candidate;
    end
    reg [31:0] value;
    reg decimal_mode;
    always @* begin
        value=0;decimal_mode=0;
        case(page)
            0:value={16'd0,errors};
            1:value={16'd0,state_probe[15:0]};
            2:value={16'd0,state_probe[31:16]};
            3:value={16'd0,state_probe[47:32]};
            4:value={16'd0,state_probe[63:48]};
            5:begin value=perf_probe[31:0];decimal_mode=1;end
            6:begin value=perf_probe[63:32];decimal_mode=1;end
            7:begin value=perf_probe[95:64];decimal_mode=1;end
            8:begin value=perf_probe[127:96];decimal_mode=1;end
            9:begin value=perf_probe[159:128];decimal_mode=1;end
            10:value={16'd0,state_probe[82:67]};
            11:value={29'd0,state_probe[66:64]};
            12:begin value={24'd0,first_error_cycle};decimal_mode=1;end
            13:value={16'd0,state_probe[123:108]};
            14:value={16'd0,state_probe[139:124]};
            15:value={16'd0,state_probe[207:192]};
        endcase
    end
    // Serial double-dabble conversion avoids a long divide/modulo datapath.
    // Header and value update atomically after 16 conversion clocks.
    reg [4:0] bit_count=0;
    reg [15:0] binary_shift=0,bcd=0;
    reg [3:0] page_q=0;
    reg decimal_q=0,overflow_q=0;
    reg [15:0] hex_q=0,adjusted;
    integer k;
    always @* begin
        adjusted=bcd;
        for(k=0;k<4;k=k+1)if(adjusted[k*4+:4]>=5)adjusted[k*4+:4]=adjusted[k*4+:4]+4'd3;
    end
    always @(posedge clk) begin
        if(bit_count==0)begin
            binary_shift<=value[15:0];bcd<=0;page_q<=page;
            decimal_q<=decimal_mode;overflow_q<=value>9999;hex_q<=value[15:0];bit_count<=1;
        end else if(bit_count<=16)begin
            bcd<={adjusted[14:0],binary_shift[15]};binary_shift<={binary_shift[14:0],1'b0};
            bit_count<=bit_count+1'b1;
        end else begin
            digits<={8'h05,4'h0,page_q,(decimal_q ? (overflow_q ? 16'hffff : bcd) : hex_q)};
            bit_count<=0;
        end
    end
endmodule

module ees331_sevenseg #(parameter SLOT_CYCLES=100000)(
    input wire clk, input wire [31:0] digits,
    output reg [7:0] seg_lo=0,seg_hi=0,digit_en=0
);
    reg [31:0] frame=0;
    reg [16:0] tick=0;
    reg [2:0] scan=0;
    function automatic [7:0] glyph(input [3:0] n);
        case(n)
            0:glyph=8'h3f;1:glyph=8'h06;2:glyph=8'h5b;3:glyph=8'h4f;
            4:glyph=8'h66;5:glyph=8'h6d;6:glyph=8'h7d;7:glyph=8'h07;
            8:glyph=8'h7f;9:glyph=8'h6f;10:glyph=8'h77;11:glyph=8'h7c;
            12:glyph=8'h39;13:glyph=8'h5e;14:glyph=8'h79;15:glyph=8'h71;
        endcase
    endfunction
    // Common cathodes are pulled down through NPN transistors: FPGA digit=1
    // selects the digit. Segments A..G,DP are also active high. Manual pp23-26.
    // Two blank clocks settle both buses before enabling a cathode.
    always @(posedge clk) begin
        if(tick==0)begin digit_en<=0;if(scan==0)frame<=digits;end
        if(tick==1)begin
            seg_lo<=(scan<4)?glyph(frame[scan*4+:4]):8'd0;
            seg_hi<=(scan>=4)?glyph(frame[scan*4+:4]):8'd0;
        end
        if(tick==2)digit_en<=8'b1<<scan;
        if(tick==SLOT_CYCLES-1)begin tick<=0;scan<=scan+1'b1;end
        else tick<=tick+1'b1;
    end
endmodule
