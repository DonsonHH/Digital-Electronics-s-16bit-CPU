`timescale 1ns/1ps
// This FSM schedules validation cases. It is outside the CPU's RUN/DRAIN FSM.
module teacher_engine(input wire clk,reset,input wire [7:0] switches,
    output wire [255:0] state_probe,output wire [159:0] perf_probe,
    output wire [63:0] check_probe,output wire [255:0] suite_probe,
    output wire [7:0] led,output wire [7:0] case_number,
    output wire [15:0] error_mask,output wire [15:0] first_error_cycle,
    output wire [6:0] passed_count,total_count,output wire [3:0] config_code
);
    `include "teacher_config.svh"
    localparam SESSION=0,SEARCH=1,SETUP=2,INIT_REQ=3,INIT_WRITE=4,START=5,RUN=6,
        FLUSH1=7,FLUSH2=8,SCAN_REQ=9,SCAN_CMP=10,SCAN_DONE=11,ADVANCE=12,DONE=13,FAIL=14,META_WAIT=15;
    reg [3:0] state=SESSION;reg [6:0] selected_case=0;reg epoch=0;
    reg [7:0] config_latched=8'hf0;
    wire [2:0] menu=config_latched[6:4];wire single_mode=config_latched[7];
    wire [3:0] profile=(single_mode&&menu<5)?4'd8+menu:(!single_mode&&menu<=7)?{1'b0,menu}:4'd0;
    assign config_code=config_latched[7:4];
    (* rom_style="distributed" *)reg [79:0]profiles[0:15];
    (* rom_style="block" *)reg [319:0]metadata[0:127];
    (* rom_style="block" *)reg [399:0]golden_frames[0:FRAME_DEPTH-1];
    (* rom_style="block" *)reg [15:0]init_data[0:16383],final_data[0:32767];
    reg [319:0]meta_q=0;reg [399:0]expected_q=0;
    reg [15:0]init_q=0,final_q=0;
    reg [63:0]target_mask=0,seen_mask=0,pass_mask=0;
    reg [6:0] pass_n=0,target_n=0;
    reg [7:0]address=0;
    reg [15:0]frame_base=0,frame_length=0,frame_index=0,final_base=0;
    reg [15:0]phase_C=0,phase_N=0,phase_S=0,phase_R=0,phase_stores=0;
    reg [31:0]total_C=0,total_N=0,total_S=0,total_R=0,total_stores=0;
    reg [255:0]phase_end_state=0,result_state=0;
    reg [159:0]result_perf=0;
    reg [15:0]errors=0,first_error=0;
    reg any_stall=0,any_redirect=0;
    reg [3:0]cv_seen=0,rf_seen=0;reg [1:0]z_seen=0;
    reg [9:0]reset_seen=0;reg [7:0]stop_seen=0;
    reg [25:0]heartbeat=0;
    initial begin
        $readmemh("suite_profiles.mem",profiles);
        $readmemh("suite_meta.mem",metadata);
        $readmemh("suite_frames.mem",golden_frames);
        $readmemh("suite_initial_dm.mem",init_data);
        $readmemh("suite_final_dm.mem",final_data);
    end
    wire prefix_reset=(!epoch && meta_q[115:112]!=0 && state>=FLUSH1 && state<=SCAN_DONE);
    wire core_reset=reset || state<=START || state==META_WAIT || state==FAIL || prefix_reset;
    wire host_en=state==INIT_WRITE || state==SCAN_REQ;
    wire host_we=state==INIT_WRITE;
    wire [15:0]host_dout;
    wire [255:0]live_state;wire [127:0]events;
    teacher_system system_i(.clk(clk),.rst(core_reset),.case_id(selected_case[5:0]),.epoch(epoch),
        .host_en(host_en),.host_we(host_we),.host_addr(address),.host_data(init_q),.host_dout(host_dout),
        .state_probe(live_state),.event_probe(events));
    reg pending=0;reg [127:0]actual_event=0;reg [139:0]actual_state=0;reg [15:0]sample_cycle=0;
    wire [127:0]mismatch=(actual_event^expected_q[255:128])&expected_q[127:0];
    reg [15:0]next_errors;
    always @* begin
        next_errors=errors;
        if(pending)begin
            if(mismatch[43:0]!=0)next_errors[0]=1;
            if(mismatch[77:44]!=0)next_errors[1]=1;
            if(mismatch[79:78]!=0)next_errors[2]=1;
            if(mismatch[127:80]!=0)next_errors[3]=1;
            if(actual_state[66:0]!=expected_q[322:256])next_errors[4]=1;
            if(actual_state[139:67]!=expected_q[395:323])next_errors[5]=1;
        end
        if(state==FLUSH2)begin
            if({phase_stores,phase_R,phase_S,phase_N,phase_C}!=meta_q[111:32])next_errors[7]=1;
            if(phase_end_state[139:0]!=meta_q[275:136])next_errors[5]=1;
            if(prefix_reset && (live_state[106:0]!=0 || events[83:80]!=0 || events[6:0]!=0 || events[45:44]!=0))next_errors[9]=1;
        end
        if(state==SCAN_CMP && host_dout!=final_q)next_errors[6]=1;
        // Host access must never conceal a CPU write or new instruction.
        if((state==SCAN_REQ || state==SCAN_CMP) && (events[6:0]!=0 || events[45:44]!=0 || events[101]))next_errors[10]=1;
        if((state==SCAN_REQ || state==SCAN_CMP) && !prefix_reset && live_state[139:0]!=phase_end_state[139:0])next_errors[10]=1;
    end
    always @(posedge clk)begin
        meta_q<=metadata[{selected_case[5:0],epoch}];
        expected_q<=golden_frames[(frame_base+frame_index)&(FRAME_DEPTH-1)];
        init_q<=init_data[{selected_case[5:0],address}];
        final_q<=final_data[final_base+address];
        actual_event<=events;actual_state<=live_state[139:0];sample_cycle<=frame_index+1'b1;
        pending<=state==RUN;
        heartbeat<=heartbeat+1'b1;
        if(reset)begin
            state<=SESSION;config_latched<=switches;selected_case<=0;epoch<=0;
            target_mask<=0;seen_mask<=0;pass_mask<=0;pass_n<=0;target_n<=0;
            errors<=0;first_error<=0;any_stall<=0;any_redirect<=0;pending<=0;
            cv_seen<=0;rf_seen<=0;z_seen<=0;reset_seen<=0;stop_seen<=0;
            result_state<=0;result_perf<=0;
            total_C<=0;total_N<=0;total_S<=0;total_R<=0;total_stores<=0;
            phase_C<=0;phase_N<=0;phase_S<=0;phase_R<=0;phase_stores<=0;
            frame_base<=0;frame_length<=0;frame_index<=0;final_base<=0;address<=0;phase_end_state<=0;
        end else begin
            if(state==SETUP)begin errors<=0;first_error<=0;end
            else begin
                errors<=next_errors;
                if(errors==0 && next_errors!=0)first_error<=sample_cycle;
            end
            if(state==SETUP)begin total_C<=0;total_N<=0;total_S<=0;total_R<=0;total_stores<=0;end
            if(state==START)begin phase_C<=0;phase_N<=0;phase_S<=0;phase_R<=0;phase_stores<=0;end
            if(state==RUN && !live_state[88] && !live_state[89])begin
                phase_C<=phase_C+1'b1;total_C<=total_C+1'b1;
                if(events[0]&&!events[1])begin phase_N<=phase_N+1'b1;total_N<=total_N+1'b1;end
                if(events[78])begin phase_S<=phase_S+1'b1;total_S<=total_S+1'b1;any_stall<=1;end
                if(events[79])begin phase_R<=phase_R+1'b1;total_R<=total_R+1'b1;any_redirect<=1;end
                if(events[45])begin phase_stores<=phase_stores+1'b1;total_stores<=total_stores+1'b1;end
                if(events[4])rf_seen[events[8:7]]<=1;
                if(events[5])z_seen[events[43]]<=1;
                if(events[6])cv_seen[events[42:41]]<=1;
            end
            if(state==FLUSH2 && prefix_reset)reset_seen[meta_q[115:112]-1]<=1;
            if(state==FLUSH2 && phase_end_state[86])stop_seen[phase_end_state[85:83]]<=1;
            case(state)
                SESSION:begin target_mask<=profiles[profile][63:0];target_n<=profiles[profile][70:64];selected_case<=0;state<=SEARCH;end
                SEARCH:begin
                    if(selected_case>=CASES)begin
                        if(pass_mask==target_mask && seen_mask==target_mask && pass_n==target_n && target_n!=0)state<=DONE;
                        else begin errors[8]<=1;state<=FAIL;end
                    end else if(target_mask[selected_case])state<=SETUP;
                    else selected_case<=selected_case+1'b1;
                end
                SETUP:begin seen_mask[selected_case]<=1;epoch<=0;address<=0;state<=INIT_REQ;end
                INIT_REQ:state<=INIT_WRITE;
                INIT_WRITE:begin
                    if(address==255)begin state<=META_WAIT;address<=0;end
                    else begin address<=address+1'b1;state<=INIT_REQ;end
                end
                META_WAIT:state<=START;
                START:begin frame_base<=meta_q[15:0];frame_length<=meta_q[31:16];frame_index<=0;final_base<=meta_q[135:120];state<=RUN;end
                RUN:begin
                    if(frame_index+1>=frame_length)state<=FLUSH1;
                    else frame_index<=frame_index+1'b1;
                end
                FLUSH1:begin phase_end_state<=live_state;state<=FLUSH2;end
                FLUSH2:begin address<=0;state<=SCAN_REQ;end
                SCAN_REQ:state<=SCAN_CMP;
                SCAN_CMP:begin
                    if(address==255)state<=SCAN_DONE;
                    else begin address<=address+1'b1;state<=SCAN_REQ;end
                end
                SCAN_DONE:begin
                    if(errors!=0)begin result_state<=phase_end_state;result_perf<={total_stores,total_R,total_S,total_N,total_C};state<=FAIL;end
                    else if(!epoch && meta_q[115:112]!=0)begin epoch<=1;state<=META_WAIT;end
                    else begin
                        pass_mask[selected_case]<=1;pass_n<=pass_n+1'b1;
                        result_state<=phase_end_state;result_perf<={total_stores,total_R,total_S,total_N,total_C};state<=ADVANCE;
                    end
                end
                ADVANCE:begin selected_case<=selected_case+1'b1;state<=SEARCH;end
                DONE:state<=DONE;
                FAIL:state<=FAIL;
                default:begin errors[11]<=1;state<=FAIL;end
            endcase
        end
    end
    reg [5:0]result_case=0;
    always @(posedge clk)if(reset)result_case<=0;else if(state==SCAN_DONE)result_case<=selected_case[5:0];
    wire terminal=(state==DONE || state==FAIL);
    assign case_number={2'd0,(terminal?result_case:selected_case[5:0])}+8'd1;
    assign state_probe=terminal?result_state:live_state;
    assign perf_probe=terminal?result_perf:{total_stores,total_R,total_S,total_N,total_C};
    assign passed_count=pass_n;assign total_count=target_n;
    assign error_mask=errors;assign first_error_cycle=first_error;
    assign led={state_probe[89],any_redirect,any_stall,(state==FAIL),(state==DONE),terminal,!terminal,heartbeat[25]};
    assign check_probe={first_error,errors,target_n,pass_n,single_mode,menu,(terminal?result_case:selected_case[5:0]),state,1'b0,!terminal,(state==DONE),terminal};
    assign suite_probe={64'h5456434e00000001,30'd0,stop_seen,reset_seen,6'd0,rf_seen,z_seen,cv_seen,seen_mask,pass_mask};
endmodule
