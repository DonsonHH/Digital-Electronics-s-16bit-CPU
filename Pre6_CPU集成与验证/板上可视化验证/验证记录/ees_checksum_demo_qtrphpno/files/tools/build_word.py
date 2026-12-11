"""English oral script, Chinese cues, exact demo procedure and bounded Q&A."""
from pathlib import Path
import json,sys
from docx import Document
from docx.shared import Inches,Pt,RGBColor
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.enum.table import WD_CELL_VERTICAL_ALIGNMENT
ROOT=Path(__file__).resolve().parents[1]

def table(doc,rows,widths):
    t=doc.add_table(rows=0,cols=len(rows[0]));t.autofit=False
    for col,width in zip(t.columns,widths):col.width=Inches(width)
    for i,row in enumerate(rows):
        cells=t.add_row().cells
        for cell,value,width in zip(cells,row,widths):
            cell.width=Inches(width);cell.text=str(value);cell.vertical_alignment=WD_CELL_VERTICAL_ALIGNMENT.CENTER
            tcpr=cell._tc.get_or_add_tcPr();shd=OxmlElement('w:shd');shd.set(qn('w:fill'),'17374B' if i==0 else 'FFFFFF' if i%2 else 'EDF4F7');tcpr.append(shd)
            borders=OxmlElement('w:tcBorders')
            for edge in ['top','left','bottom','right']:
                el=OxmlElement('w:'+edge);el.set(qn('w:val'),'single');el.set(qn('w:sz'),'4');el.set(qn('w:color'),'D9D9D9');borders.append(el)
            tcpr.append(borders)
            margin=OxmlElement('w:tcMar')
            for name in ['top','left','bottom','right']:
                e=OxmlElement('w:'+name);e.set(qn('w:w'),'95');e.set(qn('w:type'),'dxa');margin.append(e)
            tcpr.append(margin)
            for p in cell.paragraphs:
                p.paragraph_format.space_after=Pt(3)
                for run in p.runs:run.font.size=Pt(9.5);run.bold=i==0;run.font.color.rgb=RGBColor.from_string('FFFFFF' if i==0 else '17374B')
        trpr=cells[0]._tc.getparent().get_or_add_trPr();trpr.append(OxmlElement('w:cantSplit'))
        if i==0:trpr.append(OxmlElement('w:tblHeader'))
    return t

def build(output):
    story=json.loads((ROOT/'data/storyboard.json').read_text(encoding='utf-8'))
    d=Document();sec=d.sections[0]
    sec.page_width=Inches(8.27);sec.page_height=Inches(11.69)
    sec.top_margin=sec.bottom_margin=Inches(.7);sec.left_margin=sec.right_margin=Inches(.76)
    for style in d.styles:
        if style.type==1:
            style.font.name='Arial';style.font.color.rgb=RGBColor(0,0,0)
            style.element.get_or_add_rPr().get_or_add_rFonts().set(qn('w:eastAsia'),'Microsoft YaHei')
    d.styles['Normal'].font.size=Pt(11)
    d.styles['Normal'].paragraph_format.line_spacing=1.10
    d.styles['Normal'].paragraph_format.space_after=Pt(6)
    for name,size in [('Title',22),('Heading 1',16),('Heading 2',12.5)]:
        d.styles[name].font.size=Pt(size);d.styles[name].font.bold=True
        d.styles[name].paragraph_format.keep_with_next=True
    d.add_paragraph('Pre6 CPU Integration and Verification','Title')
    d.add_paragraph('英文讲稿、五人分工与板上演示 / EES-331 可视化验证版')
    d.add_paragraph('CPU v1.6 AC1 · ISA v1.5 · Vivado 2025.2 · 2026-11-04')
    d.add_paragraph('对应更新版PPT的19页正文、8页备用。英文正文1306词，讲解预算13分50秒，另留70秒用于交接、指图和短演示。时间是排练预算，不是实测语速。')
    d.add_heading('五人分工合作表',1)
    roles={'A':('ISA、设计流程','熟悉字段、真实源和标志语义；与B核对ISA到硬件的映射。'),
           'B':('架构、接口、板级连接','沿图解释五级和同步存储边界；与C核对控制、与D核对观察通路。'),
           'C':('冒险、模式、分支和精确停止','讲清ready前递与load-use一拍；与D区分仿真案例和实板范围。'),
           'D':('方法、Baseline、checksum、数码管与S1','4.1～4.4详细解释；熟练操作页02/05/09和S1，交接E核对计数。'),
           'E':('周期模型、多指标性能和交付','能解释CPI/IPC、时间换算、资源范围及限制；记录整组排练时间。')}
    rows=[['讲者 / 页码','预算','职责与协作']]
    for who,(topic,cue) in roles.items():
        rr=[r for r in story if r['speaker']==who];seconds=sum(r['seconds'] for r in rr)
        rows.append([f"{who} / P{rr[0]['page']}–{rr[-1]['page']}",f'{seconds//60}:{seconds%60:02}',topic+'。'+cue])
    table(d,rows,[1.05,.7,5.0])
    d.add_paragraph('准备顺序：个人按本页讲稿练习→按表交叉核对→A至E整组计时。C的分支与停止两页简讲，D的验证方法和两个实例保留解释时间。')
    for who,(topic,_) in roles.items():
        h=d.add_heading(f'Speaker {who} / {topic}',1);h.paragraph_format.page_break_before=True
        for r in [x for x in story if x['speaker']==who]:
            d.add_heading(f"Slide {r['page']} · {r['code']} {r['title']}",2)
            p=d.add_paragraph(f"目标 {r['seconds']} 秒");p.paragraph_format.keep_with_next=True
            p=d.add_paragraph(r['speech']);p.paragraph_format.keep_together=True;p.paragraph_format.keep_with_next=True
            p=d.add_paragraph('中文理解与指图：'+r['cue']);p.paragraph_format.keep_together=True
    h=d.add_heading('板上演示步骤 / 演讲者D',1);h.paragraph_format.page_break_before=True
    d.add_paragraph('先说当前运行的是固定checksum镜像；拨码只切换显示页面。CPU保持100MHz，运行结束后保留结果供人看。下述数码管值已在本次实物上由用户确认。')
    table(d,[['步骤','看什么','英文说明'],['1','LED0闪，LED2/3/5亮','HALTED and PASS are separate. The stall indicator remembers an event.'],['2','0502 1232','Page two shows R1, the checksum, in hexadecimal.'],['3','0505 0055','Page five shows fifty-five CPU cycles in decimal.'],['4','0509 0008','Page nine shows eight memory writes.'],['5','按住S1约2秒，再松开','Reset clears the result and PASS; release reruns the same program.']],[.45,1.65,4.65])
    d.add_paragraph('页号按SW3 SW2 SW1 SW0四位逻辑值选择，SW0为最低位。不要混淆物理拨动方向；观察左四位确认页号。不操作SW8启动配置开关。已验证的切换：0509页翻SW2/SW3→0505；0505页翻SW0/SW1/SW2→0502。')
    d.add_paragraph('按S1期间CPU计数为0；松开后经过约20.97ms复位释放等待，再执行55拍。该等待、按键时间、数码管刷新与JTAG开销均不在55拍内。无需电脑释放复位。')
    h=d.add_heading('性能口径与可比较指标',1);h.paragraph_format.page_break_before=True
    d.add_paragraph('CPI=C/N；IPC=N/C；执行时间T=C/f。N含HALT。C=N+4+S+2R仅用于当前固定一拍IM/DM、正常HALT的五程序；R为实际成立的重定向次数。')
    e=json.loads((ROOT/'data/material_evidence.json').read_text(encoding='utf-8'))
    table(d,[['程序','C/N/S/R','CPI / IPC','100MHz换算ns'],*[[r['program'],f"{r['C']}/{r['N']}/{r['S']}/{r['R']}",f"{r['CPI']:.2f} / {r['IPC']:.3f}",str(r['time_ns_at_100MHz'])] for r in e['programs']]],[1.65,1.5,1.55,2.05])
    d.add_paragraph('checksum停顿占比16/55=29.1%，固定开销4/55=7.3%；每个复制并校验字折合55/8=6.875拍。550ns是按设计时钟换算的单次内核运行时间，不是包含S1重启的持续任务吞吐率。')
    d.add_paragraph('本轮另外复跑九套完整CPU回归（19次原生工具调用），以及48个独立ISA案例，其中10个带复位重跑，产生58行结果。这些是XSim证据；不计作新增实板程序。checksum检查每次有效C/V更新，但本程序未产生V=1；有符号溢出置位的边界由ALU/标志回归覆盖。')
    d.add_paragraph('资源：本次完整演示top为1578 LUT、3341 FF、2 BRAM18、0 DSP；同一报告中的core层次归属为345 LUT、268 FF。检查器+显示+扫描为166 LUT、224 FF。不能将裸core与别人的完整SoC比较。10ns布线setup/hold裕量1.339/0.082ns；未搜索最高频率。0.124W功耗为低置信估计，未导入仿真活动、未实测能耗。')
    h=d.add_heading('Common questions / 英文答辩',1);h.paragraph_format.page_break_before=True
    qa=[
    ('Are these waveforms captured from the board?','The five screenshots are native XSim simulation waveforms. VIO reads hardware state and counters. The new board demonstration additionally checks real events in FPGA logic and displays the results. A hardware cycle waveform would normally use ILA.'),
    ('Does HALT prove the CPU is correct?','No. HALT reports stopping. PASS requires the selected-program event sequence, data, flags, counters and stop record to match independent expectations.'),
    ('Do you only check the final checksum?','No. The checker compares sixteen load writeback values, including all eight destination readbacks, and all eight ordered stores. It also checks the arithmetic writebacks and timing. A checksum alone could miss compensating errors.'),
    ('Where do the expected values come from?','A separate ISA-level Python calculation uses the instruction and data images without importing the RTL decoder or simulation outputs. The event results are cross-checked against the archived independent oracle. The pipeline schedule follows the documented one-cycle load-use contract.'),
    ('How do you know the checker can fail?','We replayed a correct observation stream and deliberately corrupted thirteen cases, including load data, store data, stalls, redirects, stopping state, counters and timeout. The valid replay passed; every corrupted case failed in simulation.'),
    ('Does checksum cover all instructions?','No. It executes MOV immediate, LDR, STR, ADD and HALT. The other legal operations, branches and fault arbitration are covered by other programs and regressions. The new visible board checker currently accepts one fixed checksum image.'),
    ('Why one hundred megahertz?','It is the board clock used by this design. The implementation was constrained to ten nanoseconds and passed routed setup and hold checks. The board then reproduced the expected results. We did not independently measure oscillator frequency or find maximum frequency.'),
    ('Does the display slow the CPU?','The CPU clock and pipeline timing are unchanged. Display scanning and decimal conversion run in peripheral logic using the same clock. Their outputs do not feed CPU execution control. The enlarged whole design was implemented and timed again.'),
    ('Why does load followed by store still stall?','Default AC1 consumes store data in EX. An adjacent load has not yet returned that value, so one interlock cycle is required by this forwarding configuration. WB-to-MEM forwarding is an offline alternative, not enabled in this demo.'),
    ('Is the displayed RF value an independent register-file read?','No. It is the existing shadow of qualified committed register writes. The CPU subsequently uses its real registers to execute the checked loads, stores and additions. We identify the shadow explicitly.'),
    ('Does S1 clear all data memory?','No. It resets the CPU, counters and checker. This program overwrites all eight destination words before reading them, so repeated runs do not depend on the previous destination contents.'),
    ('Can we compare your CPI with a modern CPU?','CPI depends on the ISA and instruction mix. For a fair performance comparison, use the same task, inputs and memory conditions, compare execution time, and report FPGA resource scope. We have not measured a competing CPU on that basis.'),
    ('Is the reported power measured?','No. The report estimates total on-chip power at zero point one two four watts with low confidence and no simulation activity file. It is not measured CPU power or an energy-per-task result.'),
    ('Why are some waveform Value columns zero?','The Value column shows the selected cursor instant. In the memory-copy screenshot the cursor is at reset. Inspect the correct time interval and valid/write-enable signals, rather than treating the Value column as the final result.'),
    ]
    for question,answer in qa:d.add_heading(question,2);p=d.add_paragraph(answer);p.paragraph_format.keep_together=True
    d.add_heading('复跑与证据入口',1)
    d.add_paragraph('板上可视化验证/README.md包含数码管全部16页、LED定义、错误位图及命令。data/material_evidence.json将真实运行记录、指标和来源绑定；data/physical_observations.json记录用户实物确认。验证记录内保留日志、CSV、VCD/WDB、bit/ltx和哈希。')
    footer=sec.footer.paragraphs[0];footer.alignment=2
    footer.add_run('Group 2 Pre6 · ')
    f=OxmlElement('w:fldSimple');f.set(qn('w:instr'),'PAGE');footer._p.append(f)
    output.parent.mkdir(parents=True,exist_ok=True);d.save(output)
    print('WORD_READY '+str(output))

if __name__=='__main__':build(Path(sys.argv[1]))
