"""One shared story for PPT notes, rehearsal script and source references."""
from pathlib import Path
import json

ROOT=Path(__file__).resolve().parents[1]
# existing = retained slide in the user's current merged PPT; authored = new slide.
ROWS=[
('A',65,'1.1','16-bit instruction encoding',1,None,
 'Our final CPU uses a sixteen-bit instruction word with four opcode bits, two destination bits, two source bits and eight immediate or offset bits. AND and OR use opcodes two and three; load and store use eight and nine. Arithmetic updates carry and overflow, while CMP updates only zero. For CMP, the fields labelled destination and source both name input registers. We keep this ISA unchanged throughout the demonstration.',
 '指字段4+2+2+8；CMP的Rs1/Rs2就是Rd/Rs字段。不要把ALU内部op与Opcode混淆。'),
('A',60,'2.1','Design process',2,None,
 'We first fixed the ISA and the one-cycle synchronous memory contract. Then we designed the modules and their interfaces, aligned the five pipeline stages, and added forwarding, interlock and event arbitration. After integration, we checked instruction effects, cycle behavior and the FPGA implementation. The new display is a passive board-level extension to this verified CPU. It does not change the instruction set or pipeline timing. Speaker B will show the integrated system.',
 '讲清先后依赖；显示电路是验收外围，不是CPU新增执行阶段。'),
('B',35,'3.1','Overall CPU architecture',3,None,
 'The datapath moves instruction data through five stages. Decoding supplies the control intent for each instruction, while arbitration coordinates dependencies and conflicting events across stages. The global mode state machine manages running, draining and stopping. These are cooperating control responsibilities, not five unrelated processors. The observation outputs let us inspect qualified actions without controlling the CPU through the display.',
 '总体图只讲DP、控制职责、跨级协作三者关系。'),
('B',45,'3.1.1','Five-stage datapath',4,None,
 'Instructions follow fetch, decode, execute, memory and writeback. The synchronous instruction-memory output supplies the instruction-data boundary, and the synchronous data-memory output supplies the load-return boundary. We do not add another register and accidentally introduce an extra cycle. Forwarding supplies ready operands; interlock waits for unavailable load data. Stores write in MEM and retain their valid tag into WB. Branches redirect in EX and continue through the remaining stages.',
 '沿五级指一次；STR和跳转自身仍沿统一五级推进。'),
('B',35,'3.2','System interfaces',5,None,
 'The core exposes separate instruction and data memory ports, together with clock, reset and stopping outputs. Addresses are sixteen bits, and data words are sixteen bits. The physical memories contain two hundred and fifty-six words each. Full-address range checking occurs before the eight-bit memory index is used. Physical LEDs, switches and display pins belong to the board wrapper, rather than the CPU instruction interface.',
 '区分core逻辑端口与板级物理引脚；不能先截断地址再检查越界。'),
('B',45,'3.2.1','Board integration with passive observation',None,'board',
 'On EES-331, the one-hundred-megahertz clock drives the same CPU and synchronous memories. Existing observation signals feed counters, an automatic checker and a display controller. None of these outputs changes operands, stalls or redirects. The FPGA runs automatically after configuration, and S1 restarts it without a computer command. VIO remains available for detailed readback, while the LEDs and eight display digits provide the visible demonstration. Speaker C will explain pipeline coordination.',
 '上电自动运行；VIO默认复位0。数码管扫描仍用同一100MHz时钟的使能，不给CPU降频。'),
('C',50,'3.3.1','Dependencies and interlock',7,None,
 'Forwarding selects the nearest valid, ready producer. ALU results can be forwarded without a data stall. A load in EX has only an address, so forwarding that value would be incorrect. For an immediate load consumer, the front end holds for one cycle and a bubble enters EX; older stages continue. The consumer then receives the loaded value from WB. Both a store address and its store data must use the correct source.',
 '重点区分有效地址与加载数据；停年轻前端、老指令继续。'),
('C',40,'3.3.2','Global running modes',None,'modes',
 'The five global modes are RUN, DRAIN HALT, DRAIN FAULT, HALTED and FAULTED. A stop request first prevents younger work while eligible older instructions finish. The stop token must reach writeback before the CPU enters HALTED or FAULTED. Reset returns the pipeline to a clean running state. The display and heartbeat keep operating after CPU execution stops.',
 '五个模式不等于五个流水级；停止标记要到WB。'),
('C',35,'3.4','Branch and cancellation',9,None,
 'This example compares equal operands, then takes JZ using the newest CMP zero result. The younger store is cancelled before it can write memory. JZ itself continues through MEM and WB. The target HALT completes at cycle nine. This annotated cycle table comes from simulation; it is not a board capture.',
 '这两页按用户要求简讲；C4最新Z，错误路径STR无副作用。'),
('C',35,'3.5','Precise HALT and faults',10,None,
 'Age determines which actions can complete. In the first example, an older store writes once before HALT finishes. In the second, LDR computes address zero-one-zero-zero in EX, then faults in MEM because the memory range ends at zero-zero-FF. The older ADD can still commit, but the younger jump is cancelled. These fault cases remain simulation evidence. Speaker D will explain our verification chain.',
 '先指C5的LDR EX，再指C6 MEM故障和年轻JUMP取消；不要声称本次checksum包含故障。'),
('D',45,'4.1','Verification method and coverage',None,'method',
 'We check both what the CPU does and how it does it. WHAT means ordered register writes, flag updates, memory writes and stopping state, compared with an independent ISA reference. HOW means completion cycles, stalls, redirects and total counts. The same contracts are checked automatically, rather than judged only by looking at a waveform. XSim explains the internal timeline. On the board, a passive checker evaluates the real execution and latches its result for the LEDs and display.',
 '总纲：WHAT为ISA可见效果；HOW为逐拍和计数。区分XSim波形、VIO实板读回、实物显示。'),
('D',60,'4.2','Baseline in XSim',13,None,
 'The baseline makes this method concrete. MOV initializes operands, ADD produces eight, and SUB produces two. SUB leaves carry high for no borrow; CMP later sets zero without changing carry or overflow. The store writes eight, and the following load returns it. At cycle nine, CMP waits one cycle for that load. At cycle twelve, JZ uses the newest zero result and cancels the wrong-path MOV. Ten instructions complete, including HALT: ten plus four pipeline cycles, one stall and two redirect cycles gives seventeen. The expected final registers and flags match the XSim execution.',
 '左表逐步WHAT；右图C9停顿/C12取消说明HOW。静态11条、实际完成10条；C=17。'),
('D',50,'4.3','Copy and checksum on the real FPGA',None,'checksum',
 'The hardware example copies eight sixteen-bit words from addresses twenty through twenty-seven to forty through forty-seven, all in hexadecimal. It then loads every destination word back and adds it to R1. Therefore, our checker sees both the original loads and the copied-data readbacks, as well as all eight stores. The sum is hexadecimal three-one-two-three-two, so its low sixteen bits are one-two-three-two. The real board reports that result, thirty-five completions, sixteen stalls, zero redirects and fifty-five cycles.',
 '源20–27，目标40–47；不是只检查校验和，16次LDR和8次store均核对。'),
('D',55,'4.3.1','Visible board results',None,'display',
 'The left four digits identify the program and selected page. Page zero-two displays the actual R1 writeback shadow as one-two-three-two in hexadecimal. Page zero-five displays fifty-five cycles in decimal; page zero-nine displays eight stores. The PASS LED means all selected-program checks matched, not just that HALT occurred. Stall and redirect LEDs remember whether those short events occurred. The CPU still runs at one hundred megahertz; only the display refresh is slow enough to see.',
 '实物演示：0502 1232、0505 0055、0509 0008；寄存器HEX、计数DEC。灯义按新版丝印LED0起算。'),
('D',35,'4.4','Reset and checker sensitivity',None,'reset',
 'We captured the physical S1 sequence: before pressing, fifty-five cycles and PASS; while held, zero counters and no PASS; after release, the same correct result and PASS again. We also tested the checker itself in simulation. A correct observation stream passed, and thirteen deliberate corruptions were rejected. These are checker tests, not thirteen extra board programs. Broader ISA and fault coverage comes from the CPU regressions. Speaker E will explain performance.',
 'S1是真实按键+原始VIO记录；13项负向在仿真，不能讲成板上13程序。'),
('E',40,'5.1','Cycle model and cost breakdown',None,'cycles',
 'For our five normal HALT programs, the measured count is completed instructions plus four pipeline cycles, plus data stalls, plus two cycles per taken redirect. HALT is included in the instruction count. For checksum this is thirty-five plus four plus sixteen, giving fifty-five. Data stalls account for twenty-nine point one percent of its total cycles. This equation assumes the current fixed-latency memories; it does not include future external-memory waits.',
 'R是实际成立重定向次数，不是所有JZ；固定4拍包括流水启动/排空影响。'),
('E',40,'5.2','Performance beyond CPI',None,'metrics',
 'We now report cycles, CPI, completion IPC and execution time for every program. Checksum has CPI one point five seven and IPC zero point six three six. At the one-hundred-megahertz design clock, fifty-five cycles convert to five hundred and fifty nanoseconds. This is kernel execution time, excluding reset, display and host communication. Different programs perform different amounts of work, so their total cycles do not rank their speed. A fair external comparison must use the same task and memory conditions.',
 'IPC和CPI互为倒数，辅助解释；ns是按设计100MHz换算，非示波器实测。'),
('E',40,'5.3','Resources and routed timing',None,'timing',
 'The new complete demonstration uses one thousand five hundred and seventy-eight LUTs, three thousand three hundred and forty-one flip-flops, and two block RAMs. The CPU core accounts for three hundred and forty-five LUTs and two hundred and sixty-eight flip-flops in this hierarchical report. At ten nanoseconds, setup and hold slack are both positive. We distinguish core area from debug and display overhead. Maximum frequency and actual energy have not been measured.',
 '整套top与裸core分开；setup1.339/hold0.082，不能由裕量直接声称Fmax。'),
('E',20,'6.1','Delivered scope',None,'delivery',
 'We deliver an unchanged CPU and ISA, a visible self-checking checksum demonstration, reproducible verification sources and evidence, and explicit performance definitions. The display makes the hardware result readable, while simulation retains detailed pipeline and fault coverage. Thank you. We can now demonstrate S1 restart and answer questions.',
 '总结对应老师四项要求。可复跑文件在板上可视化验证目录；没有宣称穷举或外存性能。'),
]

def build():
    data=[]
    for i,(speaker,seconds,code,title,existing,authored,speech,cue) in enumerate(ROWS,1):
        data.append(dict(page=i,speaker=speaker,seconds=seconds,code=code,title=title,
                         existing=existing,authored=authored,speech=speech,cue=cue))
    (ROOT/'data/storyboard.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('STORYBOARD',len(data),'slides',sum(r['seconds'] for r in data),'seconds',sum(len(r['speech'].split()) for r in data),'words')
    return data

if __name__=='__main__':build()
