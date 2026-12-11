`timescale 1ns/1ps
module tb_checksum_demo;
    reg clk=0;always #5 clk=~clk;
    reg btn_n=1,debug_reset=0;reg [7:0]sw=0;
    wire [7:0] led,seg_lo,seg_hi,digit_en;
    wire [255:0] state_probe;wire [159:0] perf_probe;wire [63:0] check_probe;wire [31:0] display_probe;
    checksum_demo #(.RELEASE_BITS(3),.DEBOUNCE_BITS(2),.SLOT_CYCLES(10)) dut(.*,.reset_btn_n(btn_n));
    integer n,frame_seen=0,trace;
    reg [7:0] scan_seen=0;
    always @(posedge clk)begin
        if(dut.rst && (dut.event_probe[45] || dut.event_probe[6:0]!=0))$fatal(1,"RESET_SIDE_EFFECT");
        #1;
        if($isunknown({led,seg_lo,seg_hi,digit_en,check_probe,display_probe}))$fatal(1,"UNKNOWN_PHYSICAL_OUTPUT");
        if(digit_en!=0 && !$onehot(digit_en))$fatal(1,"SCAN_NOT_ONEHOT");
        if((digit_en & 8'h0f)!=0 && seg_hi!=0)$fatal(1,"WRONG_SEGMENT_BANK");
        if((digit_en & 8'hf0)!=0 && seg_lo!=0)$fatal(1,"WRONG_SEGMENT_BANK");
        scan_seen=scan_seen|digit_en;
    end
    task automatic check_finish;
        begin
            wait(check_probe[0]===1);#1;
            if(check_probe[1]!==1 || dut.errors!==0)$fatal(1,"CHECKSUM_CHECKER_FAIL errors=%h first=%d",dut.errors,dut.first_error);
            if(perf_probe!=={32'd8,32'd0,32'd16,32'd35,32'd55})$fatal(1,"WRONG_COUNTERS");
            if(state_probe[63:0]!==64'h0020000012320000)$fatal(1,"WRONG_RF");
            if(led[7:1]!==7'b0010110)$fatal(1,"WRONG_NEW_LED_MAPPING %b",led);
            repeat(10)@(negedge clk);
            if(dut.errors!==0)$fatal(1,"POST_HALT_CHECKER_FAIL");
        end
    endtask
    task automatic page_check(input [3:0] p,input [15:0] expected_value);
        begin
            @(negedge clk);sw=p;
            repeat(80)@(negedge clk);
            if(display_probe!=={8'h05,4'h0,p,expected_value})$fatal(1,"PAGE_FAIL page=%h got=%h",p,display_probe);
        end
    endtask
    initial begin
        trace=$fopen("demo_trace.csv","w");
        $fdisplay(trace,"time_ns,state,perf,checker,display,led");
        $dumpfile("demo.vcd");$dumpvars(0,tb_checksum_demo);
        check_finish();
        page_check(0,0);page_check(1,0);page_check(2,16'h1232);page_check(3,0);page_check(4,16'h0020);
        page_check(5,16'h0055);page_check(6,16'h0035);page_check(7,16'h0016);page_check(8,0);page_check(9,16'h0008);
        page_check(10,16'h0022);page_check(11,0);page_check(12,0);page_check(13,16'h0047);page_check(14,0);page_check(15,16'h0001);
        if(scan_seen!==8'hff)$fatal(1,"NOT_ALL_DIGITS_SCANNED");
        // Physical S1 reset after stop: clear checker/counters, then restart.
        @(negedge clk);btn_n=0;repeat(12)@(negedge clk);
        if(!dut.rst || perf_probe!==0 || dut.done || dut.errors!=0)$fatal(1,"S1_RESET_FAIL");
        btn_n=1;check_finish();
        // Also interrupt a run before completion and verify a clean new epoch.
        debug_reset=1;repeat(10)@(negedge clk);debug_reset=0;
        wait(!dut.rst);repeat(12)@(negedge clk);
        btn_n=0;repeat(12)@(negedge clk);btn_n=1;check_finish();
        $display("DEMO_SIM_PASS cycles=55 completed=35 stalls=16 redirects=0 stores=8 pages=16 restarts=3");
        $fclose(trace);$finish;
    end
    always @(negedge clk)$fdisplay(trace,"%0t,%h,%h,%h,%h,%h",$time,state_probe,perf_probe,check_probe,display_probe,led);
    initial begin #100000;$fatal(1,"DEMO_TIMEOUT");end
endmodule
