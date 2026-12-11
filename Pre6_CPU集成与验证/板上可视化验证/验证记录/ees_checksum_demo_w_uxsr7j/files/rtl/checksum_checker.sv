`timescale 1ns/1ps
// Passive observer only: no output returns to the CPU datapath or control.
// Inputs are sampled before the same edge that commits WB and the DM write.
module checksum_checker #(parameter WATCHDOG_CYCLES=128)(
    input wire clk, rst,
    input wire [255:0] state_probe,
    input wire [159:0] perf_probe,
    input wire [127:0] event_probe,
    output reg done=0, passed=0,
    output reg [15:0] errors=0,
    output reg [7:0] first_error_cycle=0,
    output reg stall_seen=0, redirect_seen=0
);
    reg [71:0] wb_gold [0:34];
    reg [39:0] store_gold [0:7];
    initial begin
        $readmemh("expected_wb.mem",wb_gold,0,34);
        $readmemh("expected_store.mem",store_gold,0,7);
    end
    reg [7:0] cycle=0;
    reg [5:0] wb_count=0;
    reg [3:0] store_count=0;
    reg [4:0] stall_count=0;
    wire wb=event_probe[0], mem_we=event_probe[45];
    wire halted=state_probe[88], fault=state_probe[89];
    wire [7:0] now_cycle=cycle+8'd1;
    // C5,C8,...,C50; generated from the ISA producer/consumer schedule.
    localparam [63:0] STALL_MASK=64'h0004924924924920;
    wire expected_stall=(now_cycle<64) ? STALL_MASK[now_cycle[5:0]] : 1'b0;
    reg [71:0] expected_wb;
    reg [39:0] expected_store;
    reg [15:0] next_errors;
    always @* begin
        expected_wb=72'd0; expected_store=40'd0;
        if(wb_count<35) expected_wb=wb_gold[wb_count];
        if(store_count<8) expected_store=store_gold[store_count];
        next_errors=errors;
        if(done) begin
            if(wb || mem_we || event_probe[6:1]!=0) next_errors[11]=1;
        end else if(fault) next_errors[0]=1;
        else if(halted) begin
            if(!state_probe[86] || !state_probe[87] || state_probe[85:83]!=3'd1 ||
               state_probe[82:67]!=16'd34 || !state_probe[90] || state_probe[106:91]!=16'd34)
                next_errors[1]=1;
            if(state_probe[63:0]!=64'h0020000012320000) next_errors[2]=1;
            if(state_probe[66:64]!=3'd0) next_errors[3]=1;
            if(perf_probe!={32'd8,32'd0,32'd16,32'd35,32'd55} || cycle!=55 ||
               wb_count!=35 || store_count!=8 || stall_count!=16) next_errors[4]=1;
            if(!state_probe[107] || state_probe[123:108]!=16'h0047 || state_probe[139:124]!=0)
                next_errors[7]=1;
        end else begin
            if(now_cycle>WATCHDOG_CYCLES) next_errors[10]=1;
            if(event_probe[78]!=expected_stall) next_errors[8]=1;
            if(event_probe[79]) next_errors[9]=1;
            // Both a missing scheduled WB and an unexpected WB are failures.
            if(wb != (wb_count<35 && now_cycle==expected_wb[71:64])) next_errors[5]=1;
            if(wb) begin
                if(wb_count>=35 || event_probe[24:9]!=expected_wb[15:0] ||
                   {event_probe[1],event_probe[3],event_probe[2],event_probe[6],event_probe[5],event_probe[4]}!=expected_wb[46:41])
                    next_errors[5]=1;
                if(event_probe[4] && (event_probe[8:7]!=expected_wb[21:20] || event_probe[40:25]!=expected_wb[37:22]))
                    next_errors[6]=1;
                if(event_probe[5] && event_probe[43]!=expected_wb[40]) next_errors[3]=1;
                if(event_probe[6] && event_probe[42:41]!=expected_wb[39:38]) next_errors[3]=1;
            end else if(event_probe[6:1]!=0) next_errors[11]=1;
            if(mem_we != (store_count<8 && now_cycle==expected_store[39:32])) next_errors[7]=1;
            if(mem_we && (store_count>=8 || !event_probe[44] ||
                          event_probe[61:46]!=expected_store[31:16] || event_probe[77:62]!=expected_store[15:0]))
                next_errors[7]=1;
        end
    end
    always @(posedge clk) begin
        if(rst) begin
            done<=0;passed<=0;errors<=0;first_error_cycle<=0;
            cycle<=0;wb_count<=0;store_count<=0;stall_count<=0;
            stall_seen<=0;redirect_seen<=0;
        end else begin
            errors<=next_errors;
            if(errors==0 && next_errors!=0) first_error_cycle<=now_cycle;
            if(done) begin
                if(next_errors!=0) passed<=0;
            end else if(halted || fault || now_cycle>WATCHDOG_CYCLES) begin
                done<=1;passed<=(next_errors==0 && halted && !fault);
            end else begin
                cycle<=now_cycle;
                if(wb && wb_count<63) wb_count<=wb_count+1'b1;
                if(mem_we && store_count<15) store_count<=store_count+1'b1;
                if(event_probe[78])begin stall_count<=stall_count+1'b1;stall_seen<=1;end
                if(event_probe[79])redirect_seen<=1;
            end
        end
    end
endmodule
