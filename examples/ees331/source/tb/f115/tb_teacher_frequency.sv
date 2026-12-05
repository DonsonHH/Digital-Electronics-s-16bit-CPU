`timescale 1ns/1ps
module tb_teacher_frequency;
    function automatic real abs_real(input real v);abs_real=(v<0.0)?-v:v;endfunction
    localparam real CPU_MHZ=115.0;
    reg ref_clk=0;always #5 ref_clk=~ref_clk;
    wire clk,diag_clk,locked;wire [49:0]frequency_data;wire [255:0]observed_state;
    board_clocks_wrapper clocks_i(.ref_clk(ref_clk),.cpu_clk(clk),.diag_clk(diag_clk),.reset(1'b0),.locked(locked));
    reg reset_btn_n=1,debug_reset=0;reg [7:0]sw=8'hf2;reg [8:0]debug_ui=0;
    wire [255:0]state_probe,suite_probe;wire [159:0]perf_probe;wire [63:0]check_probe;wire [31:0]display_probe;
    wire [7:0]led,seg_lo,seg_hi,digit_en;
    frequency_runtime #(.RELEASE_BITS(3),.DEBOUNCE_BITS(2),.SLOT_CYCLES(10),.WINDOW_CYCLES(40960)) dut(.*);
    reg [7:0]digits_seen=0;integer i,page_index,page_fd;reg [3:0]selected_page;
    always @(posedge clk)begin
        #1;
        if($isunknown({led,seg_lo,seg_hi,digit_en,display_probe}))$fatal(1,"BOARD_UNKNOWN_IO");
        if(digit_en!=0&&!$onehot(digit_en))$fatal(1,"BOARD_MULTI_DIGIT");
        digits_seen=digits_seen|digit_en;
        if(led[4])$fatal(1,"BOARD_CHECKER_FAIL %h",check_probe);
    end
    task automatic snapshot(input [191:0] label);
        begin
            $fdisplay(page_fd,"%0s,%02h,%08h,%02h,%064h,%040h,%016h,%064h",label,sw,display_probe,led,state_probe,perf_probe,check_probe,suite_probe);
        end
    endtask
    task automatic finished;
        begin wait(led[2]);#1;if(!led[3]||led[4])$fatal(1,"BOARD_NOT_PASS");repeat(100)@(negedge clk);end
    endtask
    initial begin
        page_fd=$fopen("board_display_2026_1.csv","w");
        $fdisplay(page_fd,"label,sw,display,led,state,perf,check,suite");
        finished();
        if(suite_probe[63:0]!==64'h3fff_ffff_ffff_ffff || suite_probe[143:128]!==16'h03ff)$fatal(1,"BOARD_ALL_CASES_OR_COVERAGE");
        if(display_probe[31:16]!==16'h3e02)$fatal(1,"BOARD_CASE_HEADER %h",display_probe);
        for(page_index=0;page_index<4;page_index=page_index+1)begin
            case(page_index)0:selected_page=4'hd;1:selected_page=4'he;2:selected_page=4'h0;3:selected_page=4'hf;endcase
            sw={4'hf,selected_page};repeat(100)@(negedge clk);snapshot("all62");
        end
        // Select the original checksum by physical switches and S1.
        @(negedge clk);reset_btn_n=0;sw=8'hc2;repeat(15)@(negedge clk);
        if(perf_probe!==0 || led[3] || suite_probe[127:0]!==0)$fatal(1,"HELD_S1_MUST_CLEAR_COUNTERS");
        reset_btn_n=1;finished();
        if(display_probe!==32'h05021232 || perf_probe!=={32'd8,32'd0,32'd16,32'd35,32'd55})$fatal(1,"BOARD_CHECKSUM_OR_DISPLAY");

        for(page_index=0;page_index<16;page_index=page_index+1)begin
            sw={4'hc,page_index[3:0]};repeat(100)@(negedge clk);snapshot("checksum_pages");
        end
        sw=8'hc2;repeat(100)@(negedge clk);snapshot("checksum_before_S1");
        reset_btn_n=0;repeat(100)@(negedge clk);
        if(perf_probe!==0 || led[3] || state_probe[63:0]!==0)$fatal(1,"CHECKSUM_HELD_S1_NOT_CLEAN");
        snapshot("checksum_S1_held");reset_btn_n=1;finished();snapshot("checksum_after_S1");
        if(display_probe!==32'h05021232 || perf_probe!=={32'd8,32'd0,32'd16,32'd35,32'd55})$fatal(1,"CHECKSUM_S1_RERUN");
        sw=8'hc5;repeat(100)@(negedge clk);if(display_probe!==32'h05050055)$fatal(1,"BOARD_DECIMAL_CYCLES");
        // Changing page/config while running does not relatch the chosen case.
        sw=8'hf9;repeat(100)@(negedge clk);if(display_probe!==32'h05090008)$fatal(1,"BOARD_CONFIG_CHANGED_WITHOUT_RESET");
        // VIO UI override is optional and reset is still required to choose.
        debug_reset=1;debug_ui=9'h152;repeat(15)@(negedge clk);debug_reset=0;finished();
        if(dut.logic_i.engine_i.target_n!==13 || !state_probe[89] || !led[7] || !led[3])$fatal(1,"EXPECTED_FAULT_MUST_PASS");
        if(digits_seen!==8'hff)$fatal(1,"BOARD_DIGITS_NOT_ALL_SCANNED");
        wait(frequency_data[0]);#1;
        if(!frequency_data[1])$fatal(1,"CLOCK_NOT_LOCKED");
        if(abs_real($signed({1'b0,frequency_data[49:26]})-$rtoi(CPU_MHZ*409.6))>1024)$fatal(1,"CPU_FREQUENCY_COUNT %d",frequency_data[49:26]);
        if(abs_real($signed({1'b0,frequency_data[25:2]})-81920)>1024)$fatal(1,"DOUBLE_FREQUENCY_COUNT %d",frequency_data[25:2]);
        $display("FREQUENCY_METER_SIM_PASS CPU_MHz=%0.3f CPU_edges=%0d diagnostic_edges=%0d window_ref_cycles=40960",CPU_MHZ,frequency_data[49:26],frequency_data[25:2]);
        $display("TEACHER_BOARD_SIM_PASS cases=62 checksum_cycles=55 expected_fault_group=PASS pages_and_S1=PASS");$fclose(page_fd);$finish;
    end
    realtime cpu_prev_t,diag_prev_t;
    initial begin
      wait(locked);repeat(6)@(posedge clk);cpu_prev_t=$realtime;
      repeat(20)begin @(posedge clk);if(abs_real(($realtime-cpu_prev_t)-(1000.0/CPU_MHZ))>0.005)$fatal(1,"CPU_PERIOD_FAIL");cpu_prev_t=$realtime;end
      repeat(6)@(posedge diag_clk);diag_prev_t=$realtime;
      repeat(20)begin @(posedge diag_clk);if(abs_real(($realtime-diag_prev_t)-5.0)>0.005)$fatal(1,"DIAGNOSTIC_PERIOD_FAIL");diag_prev_t=$realtime;end
      $display("ACTUAL_IP_PERIODS_PASS CPU_MHz=%0.3f diagnostic_MHz=200 checked=20each",CPU_MHZ);
    end
    initial begin #3000000;$fatal(1,"BOARD_TIMEOUT");end
endmodule
