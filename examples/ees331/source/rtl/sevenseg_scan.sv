`timescale 1ns/1ps
// Reused without functional changes from the board-accepted checksum scanner.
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
