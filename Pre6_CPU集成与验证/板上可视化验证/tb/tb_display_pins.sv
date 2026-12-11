`timescale 1ns/1ps
module tb_display_pins;
    reg clk=0;always #5 clk=~clk;
    reg [31:0] digits=32'h01234567;
    wire [7:0]seg_lo,seg_hi,digit_en;
    ees331_sevenseg #(.SLOT_CYCLES(10)) dut(.*);
    reg [7:0] codes[0:15];integer i,index,checked=0;reg [7:0] seen=0;
    initial begin
        // Segment truth table A B C D E F G; active-high cathode selects.
        codes[0]=8'h3f;codes[1]=8'h06;codes[2]=8'h5b;codes[3]=8'h4f;
        codes[4]=8'h66;codes[5]=8'h6d;codes[6]=8'h7d;codes[7]=8'h07;
        codes[8]=8'h7f;codes[9]=8'h6f;codes[10]=8'h77;codes[11]=8'h7c;
        codes[12]=8'h39;codes[13]=8'h5e;codes[14]=8'h79;codes[15]=8'h71;
        // Ignore the first frame. Verify physical pins, not an internal glyph.
        repeat(90)@(negedge clk);
        for(i=0;i<160;i=i+1)begin
            @(negedge clk);
            for(index=0;index<8;index=index+1)if(digit_en[index])begin
                if(digit_en!==(8'b1<<index))$fatal(1,"PHYSICAL_MULTI_SELECT");
                if(index<4)begin
                    if(seg_lo!==codes[digits[index*4+:4]] || seg_hi!==0)$fatal(1,"LOW_DIGIT_PATTERN");
                end else if(seg_hi!==codes[digits[index*4+:4]] || seg_lo!==0)$fatal(1,"HIGH_DIGIT_PATTERN");
                seen[index]=1;checked=checked+1;
            end
        end
        if(seen!==8'hff)$fatal(1,"MISSING_DIGIT");
        digits=32'hfedcba98;seen=0;
        repeat(90)@(negedge clk);
        for(i=0;i<160;i=i+1)begin
            @(negedge clk);
            for(index=0;index<8;index=index+1)if(digit_en[index])begin
                if(index<4)begin
                    if(seg_lo!==codes[digits[index*4+:4]] || seg_hi!==0)$fatal(1,"LOW_HEX_PATTERN");
                end else if(seg_hi!==codes[digits[index*4+:4]] || seg_lo!==0)$fatal(1,"HIGH_HEX_PATTERN");
                seen[index]=1;checked=checked+1;
            end
        end
        if(seen!==8'hff)$fatal(1,"MISSING_HEX_DIGIT");
        $display("DISPLAY_PINS_PASS glyphs=16 digits=8 sampled_active_slots=%0d",checked);$finish;
    end
    initial begin #10000;$fatal(1,"DISPLAY_TIMEOUT");end
endmodule
