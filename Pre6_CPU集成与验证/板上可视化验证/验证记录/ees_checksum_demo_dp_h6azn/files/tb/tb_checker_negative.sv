`timescale 1ns/1ps
// Replay a real, correct public observation stream, then corrupt one contract
// field at a time. The checker must reject each corruption; no CPU is modified.
module tb_checker_negative;
    reg clk=0;always #5 clk=~clk;
    reg debug_reset=1;
    wire [255:0] live_state;wire [159:0] live_perf;wire [127:0] live_event;
    wire [7:0] led;wire live_reset;
    ees331_application #(.IM_INIT_FILE("dut_im.mem"),.DM_INIT_FILE("dut_dm.mem"),.RELEASE_BITS(3)) source_i(
        .clk(clk),.reset_btn_n(1'b1),.debug_reset(debug_reset),.state_probe(live_state),.perf_probe(live_perf),
        .event_probe(live_event),.led(led),.core_reset(live_reset));
    reg [255:0] states[0:79];reg [159:0] perfs[0:79];reg [127:0] events[0:79];
    reg rst=1;reg [255:0] state_probe=0;reg [159:0] perf_probe=0;reg [127:0] event_probe=0;
    wire done,passed,stall_seen,redirect_seen;wire [15:0] errors;wire [7:0] first_error_cycle;
    checksum_checker checker_i(.*);
    integer i,j,tests=0,fd;
    task automatic replay(input integer mutation,input integer error_bit);
        begin
            @(negedge clk);rst=1;event_probe=0;state_probe=0;perf_probe=0;
            repeat(2)@(negedge clk);rst=0;
            for(j=0;j<80;j=j+1)begin
                state_probe=states[j];perf_probe=perfs[j];event_probe=events[j];
                if(mutation==1 && j==6)event_probe[25]=!event_probe[25]; // wrong load value
                if(mutation==2 && j==7)event_probe[62]=!event_probe[62]; // wrong DM write
                if(mutation==3 && j==4)event_probe[78]=0; // missing load-use stall
                if(mutation==4 && j==9)event_probe[79]=1; // spurious redirect
                if(mutation==5 && j>=55)perf_probe[31:0]=56;
                if(mutation==6 && j>=55)state_probe[16]=!state_probe[16];
                if(mutation==7 && j==19)state_probe[89]=1;
                if(mutation==8 && j==6)event_probe[0]=0;
                if(mutation==9 && j>=55)state_probe[64]=!state_probe[64];
                if(mutation==10 && j>=55)state_probe[67]=!state_probe[67];
                if(mutation==11 && j==65)begin event_probe[45]=1;event_probe[44]=1;end
                if(mutation==12 && j==2)state_probe[88]=1; // premature HALT cannot pass
                @(negedge clk);
            end
            if(!done)$fatal(1,"REPLAY_NO_DONE mutation=%0d",mutation);
            if(mutation==0)begin
                if(!passed || errors!=0)$fatal(1,"LEGIT_REPLAY_REJECTED %h",errors);
            end else if(passed || !errors[error_bit])$fatal(1,"MUTATION_ESCAPED id=%0d errors=%h",mutation,errors);
            $fdisplay(fd,"%0d,%0d,%h,%0d",mutation,passed,errors,first_error_cycle);
            tests=tests+1;
        end
    endtask
    initial begin
        fd=$fopen("checker_negative.csv","w");$fdisplay(fd,"mutation,passed,error_mask,first_error_cycle");
        repeat(5)@(negedge clk);debug_reset=0;
        wait(!live_reset);
        for(i=0;i<80;i=i+1)begin
            @(posedge clk);states[i]=live_state;perfs[i]=live_perf;events[i]=live_event;
        end
        replay(0,0);
        replay(1,6);replay(2,7);replay(3,8);replay(4,9);replay(5,4);replay(6,2);
        replay(7,0);replay(8,5);replay(9,3);replay(10,1);replay(11,11);replay(12,4);
        @(negedge clk);rst=1;event_probe=0;state_probe=0;perf_probe=0;
        repeat(2)@(negedge clk);rst=0;
        repeat(140)@(negedge clk);
        if(!done || passed || !errors[10])$fatal(1,"WATCHDOG_ESCAPED");
        tests=tests+1;$fdisplay(fd,"13,%0d,%h,%0d",passed,errors,first_error_cycle);
        $display("NEGATIVE_CHECKER_PASS tests=%0d positive_replay=1 rejected_corruptions=13",tests);
        $fclose(fd);$finish;
    end
    initial begin #300000;$fatal(1,"NEGATIVE_TIMEOUT");end
endmodule
