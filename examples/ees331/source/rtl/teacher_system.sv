`timescale 1ns/1ps
// One unchanged CPU. Case storage and the host initialization/readback owner
// belong only to the validation wrapper; CPU IM/DM remain one-edge memories.
module teacher_system #(parameter [63:0] BUILD_ID=64'h5456434e00000001)(
    input wire clk,rst,input wire [5:0] case_id,input wire epoch,
    input wire host_en,host_we,input wire [7:0] host_addr,input wire [15:0] host_data,
    output wire [15:0] host_dout,
    output wire [255:0] state_probe,output wire [127:0] event_probe
);
    (* rom_style="block" *) reg [15:0] instruction_rom[0:16383];
    (* ram_style="block" *) reg [15:0] data_ram[0:255];
    reg [15:0] im_q=0,restart_q=0,dm_q=0;
    integer i;
    initial begin
        $readmemh("suite_im.mem",instruction_rom,0,16383);
        for(i=0;i<256;i=i+1)data_ram[i]=0;
    end
    wire [15:0] im_addr,dm_addr,dm_data,wb_pc,wb_data,fetch_pc,stop_pc,last_pc;
    wire im_en,dm_en,dm_we,halted,fault,wvalid,wfault,whalt,wstore,rw,zw,cvw,stall,redirect;
    wire stop_valid,stop_pc_valid,last_valid;wire [1:0]rd;wire [2:0]wb_flags,flags,reason;wire [3:0]pipeline;
    wire [15:0] im_dout=epoch?restart_q:im_q;
    datapath_core core(.clk(clk),.rst(rst),.im_addr(im_addr),.im_en(im_en),.im_dout(im_dout),
        .dm_addr(dm_addr),.dm_en(dm_en),.dm_we(dm_we),.dm_din(dm_data),.dm_dout(dm_q),.halted(halted),.fault(fault),
        .observe_wb_valid(wvalid),.observe_wb_fault(wfault),.observe_wb_halt(whalt),.observe_wb_store(wstore),
        .observe_rf_we(rw),.observe_z_we(zw),.observe_cv_we(cvw),.observe_wb_rd(rd),.observe_wb_pc(wb_pc),
        .observe_wb_data(wb_data),.observe_wb_flags(wb_flags),.observe_stall(stall),.observe_redirect(redirect),
        .observe_fetch_pc(fetch_pc),.observe_pipeline_valid(pipeline),.observe_flags(flags),
        .stop_valid(stop_valid),.stop_pc_valid(stop_pc_valid),.stop_pc(stop_pc),.stop_reason(reason),
        .last_completed_valid(last_valid),.last_completed_pc(last_pc));
    always @(posedge clk)if(im_en)begin
        im_q<=instruction_rom[{case_id,im_addr[7:0]}];
        case(im_addr[7:0])
            0:restart_q<=16'h1c20;
            1:restart_q<=16'h8300;
            2:restart_q<=16'he000;
            default:restart_q<=16'hb000;
        endcase
    end
    wire physical_en=host_en||dm_en;
    wire physical_we=host_en?host_we:dm_we;
    wire [7:0] physical_addr=host_en?host_addr:dm_addr[7:0];
    wire [15:0] physical_data=host_en?host_data:dm_data;
    always @(posedge clk)if(physical_en)begin
        if(physical_we)data_ram[physical_addr]<=physical_data;
        else dm_q<=data_ram[physical_addr];
    end
    assign host_dout=dm_q;
    reg [15:0]rf_shadow[0:3];reg last_store_valid=0;
    reg [15:0]last_addr=0,last_data=0;
    always @(posedge clk)begin
        if(rst)begin
            for(integer r=0;r<4;r=r+1)rf_shadow[r]<=0;
            last_store_valid<=0;last_addr<=0;last_data<=0;
        end else begin
            if(rw)rf_shadow[rd]<=wb_data;
            if(dm_we)begin last_store_valid<=1;last_addr<=dm_addr;last_data<=dm_data;end
        end
    end
    assign state_probe={BUILD_ID,50'd0,1'b0,rst,last_data,last_addr,last_store_valid,
                        last_pc,last_valid,fault,halted,stop_pc_valid,stop_valid,reason,stop_pc,flags,
                        rf_shadow[3],rf_shadow[2],rf_shadow[1],rf_shadow[0]};
    assign event_probe={26'd0,im_en,rst,fetch_pc,pipeline,redirect,stall,dm_data,dm_addr,dm_we,dm_en,
                        wb_flags,wb_data,wb_pc,rd,cvw,zw,rw,wstore,whalt,wfault,wvalid};
endmodule
