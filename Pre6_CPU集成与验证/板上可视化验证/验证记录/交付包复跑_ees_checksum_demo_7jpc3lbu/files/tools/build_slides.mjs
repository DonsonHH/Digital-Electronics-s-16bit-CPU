import fs from 'node:fs/promises';
import path from 'node:path';
import {pathToFileURL} from 'node:url';
const runtime='C:/Users/Donson/.cache/codex-runtimes/codex-primary-runtime/dependencies';
process.env.RUNTIME_NODE_MODULES=runtime+'/node/node_modules';
const {Presentation,PresentationFile}=await import(pathToFileURL(runtime+'/node/node_modules/@oai/artifact-tool/dist/artifact_tool.mjs').href);
const skill='C:/Users/Donson/.codex/plugins/cache/openai-primary-runtime/presentations/26.1103.10131/skills/presentations';
const {finalizePresentation,applyPresentationChartFont}=await import(pathToFileURL(skill+'/container_tools/artifact_tool_utils.mjs').href);
const root=path.resolve(process.argv[2]),out=path.resolve(process.argv[3]);
await fs.mkdir(out,{recursive:true});await fs.mkdir(path.join(out,'output'),{recursive:true});await fs.mkdir(path.join(out,'previews'),{recursive:true});
const evidence=JSON.parse(await fs.readFile(path.join(root,'data/material_evidence.json'),'utf8'));
const story=JSON.parse(await fs.readFile(path.join(root,'data/storyboard.json'),'utf8'));
const p=Presentation.create({slideSize:{width:1280,height:720}}), index={};
const c={navy:'#17374B',teal:'#008797',ink:'#243C49',muted:'#527080',pale:'#EDF4F7',grid:'#CDDDE4',orange:'#D38A28',green:'#168451',red:'#B33B3B'};
const no={fill:'none',width:0,style:'solid'};
function text(s,t,x,y,w,h,size=27,color=c.ink,bold=false,align='left'){
 const q=s.shapes.add({geometry:'textbox',position:{left:x,top:y,width:w,height:h},fill:'none',line:no});q.text=String(t);
 q.text.style={typeface:'Arial',fontSize:size,color,bold,alignment:align,verticalAlignment:'top',autoFit:'none',wrap:'square',insets:0};return q;
}
function rect(s,x,y,w,h,fill='none',stroke=c.grid){return s.shapes.add({geometry:'rect',position:{left:x,top:y,width:w,height:h},fill,line:{fill:stroke,width:1,style:'solid'}});}
function line(s,x1,y1,x2,y2,color=c.teal,arrow=false){return s.shapes.add({geometry:'connector',kind:'straight',position:{left:Math.min(x1,x2),top:Math.min(y1,y2),width:Math.abs(x2-x1),height:Math.abs(y2-y1),horizontalFlip:x2<x1,verticalFlip:y2<y1},line:{fill:color,width:2,style:'solid'},tail:{type:arrow?'triangle':'none'}});}
function block(s,t,x,y,w,h){rect(s,x,y,w,h,c.pale);text(s,t,x+15,y+15,w-30,h-30,29,c.navy,true,'center');}
function table(s,rows,x,y,w,widths,rh=48,size=25){
 const t=s.tables.add({rows:rows.length,columns:rows[0].length,left:x,top:y,width:w,height:rh*rows.length,columnWidths:widths,values:rows.map(r=>r.map(String))});
 t.borders.assign({fill:c.grid,width:.8,style:'solid'});
 rows.forEach((r,i)=>{t.rows[i].height=rh;r.forEach((_,j)=>{const z=t.getCell(i,j);z.fill=i===0?c.navy:i%2?'#FFFFFF':c.pale;z.text.style={typeface:'Arial',fontSize:size,bold:i===0,color:i===0?'#FFFFFF':c.ink,alignment:j===0?'left':'center',verticalAlignment:'middle',insets:6,autoFit:'none'};});});return t;
}
function make(key,title,code){
 const s=p.slides.add();s.background.fill='#FFFFFF';index[key]=p.slides.items.length;
 text(s,code.startsWith('A')?'BACKUP / EVIDENCE':code.startsWith('5')?'5 Performance and Trade-offs':code.startsWith('3')?'3 Architecture and Execution':code.startsWith('6')?'6 Delivery':'4 Functional Verification',52,19,1176,27,18,c.muted);
 text(s,code+' '+title,52,52,1176,62,39,c.navy,true);line(s,52,120,1228,120);
 text(s,'Group 2 Pre6',52,687,700,22,16,c.muted);text(s,code,1040,687,188,22,16,c.muted,false,'right');
 const cfg=story.find(r=>r.authored===key);
 s.speakerNotes.text=[cfg?`Speaker ${cfg.speaker}; ${cfg.seconds} seconds.\n${cfg.speech}\n\nChinese cue: ${cfg.cue}`:'Backup; not part of the timed main talk.',
 'CPU v1.6 AC1; ISA v1.5. Production core, memories and pipeline timing unchanged.',
 ...Object.entries(evidence.records).map(([k,v])=>`${k}: ${v.record} SHA256 ${v.sha256}`)].join('\n');return s;
}
{
 const s=make('board','Board integration with visible checks','3.2.1');
 block(s,'Reviewed application\nAC1 CPU + IM / DM\nExisting event counters',52,205,380,185);
 block(s,'Passive checker\nWB / stores / cycles\nPASS + error mask',505,205,350,185);
 block(s,'Human display\nLED status\nEight numeric digits',928,205,300,185);
 line(s,432,296,505,296,c.teal,true);line(s,855,296,928,296,c.teal,true);
 line(s,467,296,467,178);line(s,467,178,1078,178);line(s,1078,178,1078,205,c.teal,true);
 text(s,'RF / counters directly to display',505,140,650,31,24,c.teal,true);
 text(s,'100 MHz / 10 ns',52,432,380,40,31,c.navy,true);
 text(s,'S1: reset and restart\nSW0–SW3: display page',928,432,300,100,27,c.ink);
 block(s,'Optional VIO readback\nAutostart without PC',505,434,350,105);
 line(s,467,296,467,486,c.muted);line(s,467,486,505,486,c.muted,true);
 line(s,685,390,685,434,c.muted,true);
 text(s,'No display/checker output changes CPU operands, stalls or redirects.',52,592,1176,52,30,c.teal,true);
 text(s,'Same ISA, instruction image and synchronous-memory contract',52,649,1176,28,23,c.muted);
}
{
 const s=make('method','Verification method: WHAT and HOW','4.1');
 text(s,'WHAT / ISA-visible effects',52,157,560,43,31,c.teal,true);
 text(s,'Ordered register writes and values\nQualified Z / C / V updates\nMemory write address, data and order\nHALT / fault and stopping PC',52,218,560,205,29);
 text(s,'HOW / cycle behavior',670,157,558,43,31,c.teal,true);
 text(s,'Exact instruction completion cycles\nLoad-use stalls and accepted redirects\nC / N / S / R / store counts\nReset, cancellation and no extra writes',670,218,558,205,29);
 line(s,632,160,632,446,c.grid);
 table(s,[['Layer','Evidence and purpose'],['Independent ISA reference','Expected effects, calculated before DUT execution'],['XSim','Self-checking assertions + detailed pipeline waveforms'],['Real EES-331','Passive checker + VIO readback + visible LEDs / digits']],52,457,1176,[335,841],46,25);
 text(s,'Correct result + correct execution behavior; waveform appearance alone is insufficient.',52,654,1176,29,23,c.teal,true);
}
{
 const s=make('checksum','Copy and checksum on FPGA','4.3');
 text(s,'Copy 8 words, then load every destination word back and accumulate',52,148,1176,40,29,c.teal,true);
 table(s,[['Source (HEX)','Destination (HEX)','Expected / checked load value'],...evidence.reference.loads.slice(0,8).map((r,i)=>[(0x20+i).toString(16).toUpperCase().padStart(4,'0'),(0x40+i).toString(16).toUpperCase().padStart(4,'0'),r.data.toString(16).toUpperCase().padStart(4,'0')])],52,204,700,[200,230,270],43,25);
 text(s,'Board checker: PASS',802,212,426,43,34,c.green,true);
 text(s,'16 load values checked\n8 ordered stores checked\n35 completion events checked',802,280,426,135,29);
 text(s,'R1 = 0x1232',802,467,426,52,41,c.teal,true);
 text(s,'low16(0x31232)',802,529,426,36,28);
 text(s,'C / N / S / R = 55 / 35 / 16 / 0',52,620,1176,44,33,c.navy,true);
}
{
 const s=make('display','Read the board without a computer','4.3.1');
 text(s,'Program 05 / page 02 / R1 in hexadecimal',52,151,1176,35,28,c.muted);
 text(s,'0502',84,211,430,90,77,c.navy,true,'center');text(s,'1232',694,211,470,90,77,c.teal,true,'center');
 line(s,622,210,622,311,c.grid);
 text(s,'Shown on EES-331 and checked through VIO',52,325,1176,32,23,c.muted);
 table(s,[['Page','Meaning','Actual value'],['02','R1 writeback shadow (HEX)','1232'],['05','CPU execution cycles (DEC)','0055'],['09','Memory writes (DEC)','0008']],52,390,650,[110,375,165],52,26);
 text(s,'Normal stopped LEDs',760,392,468,40,29,c.navy,true);
 text(s,'LED0: heartbeat blinks\nLED2: HALTED\nLED3: checker PASS\nLED5: stall occurred',760,450,468,157,28,c.green);
 text(s,'SW0–SW3 select the page. S1 resets and restarts. CPU remains at 100 MHz.',52,644,1176,33,25,c.teal,true);
}
{
 const s=make('reset','Physical reset and checker sensitivity','4.4');
 table(s,[['Physical S1','Before press','Held','Released / stopped'],['Cycles C','55','0','55'],['R1 shadow (HEX)','1232','0000','1232'],['Checker PASS','1','0','1']],52,170,1176,[280,290,290,316],58,29);
 text(s,'Captured on this EES-331 build and confirmed by the operator',52,425,1176,36,28,c.teal,true);
 text(s,'Checker verification in XSim',52,490,590,38,29,c.navy,true);
 text(s,'1 correct replay accepted\n13 deliberate corruptions rejected',52,541,590,85,28);
 text(s,'Separate evidence',724,490,504,38,29,c.navy,true);
 text(s,'9 CPU suites + 48 ISA cases\n5 programs + display tests rerun',724,541,504,85,28);
 text(s,'Negative checker tests are simulation tests, not additional board programs.',52,651,1176,29,23,c.muted);
}
{
 const s=make('cycles','Cycle model and pipeline costs','5.1');
 text(s,'C = N + 4 + S + 2R',52,153,1176,56,43,c.navy,true);
 const chart=s.charts.add('bar',{position:{left:26,top:242,width:770,height:374},categories:evidence.programs.map(r=>r.program),series:[{name:'N completed',values:evidence.programs.map(r=>r.N),fill:c.navy},{name:'Fixed 4',values:evidence.programs.map(()=>4),fill:'#A8BAC3'},{name:'S stalls',values:evidence.programs.map(r=>r.S),fill:c.orange},{name:'2R redirect cost',values:evidence.programs.map(r=>2*r.R),fill:c.teal}],barOptions:{direction:'bar',grouping:'stacked',overlap:100,gapWidth:85},hasLegend:true,legend:{position:'bottom',textStyle:{fontSize:21,typeface:'Arial'}},xAxis:{textStyle:{fontSize:22,typeface:'Arial'}},yAxis:{minimumScale:0,maximumScale:60,majorUnit:20,textStyle:{fontSize:22,typeface:'Arial'},majorGridlines:{fill:c.grid,width:1,style:'solid'}},chartFill:'#FFFFFF',plotAreaFill:'#FFFFFF'});applyPresentationChartFont(chart,{fontFamily:'Arial'});
 text(s,'Checksum',858,247,370,40,31,c.navy,true);
 text(s,'35 + 4 + 16 = 55\n\nData stalls: 29.1%\nFixed overhead: 7.3%\nCompletion IPC: 0.636',858,310,370,238,29);
 text(s,'N includes HALT. R counts taken redirects. Applies to these fixed-latency HALT programs.',52,648,1176,35,23,c.muted);
}
{
 const s=make('metrics','Performance beyond CPI','5.2');
 text(s,'Fresh XSim counts for all five programs; checksum also matches current board readback',52,140,1176,29,23,c.muted);
 table(s,[['Program','C','CPI','IPC','Time ns','Stall %','Redirect %'],...evidence.programs.map(r=>[r.program,r.C,r.CPI.toFixed(2),r.IPC.toFixed(3),r.time_ns_at_100MHz,r.data_stall_pct.toFixed(1),r.redirect_overhead_pct.toFixed(1)])],52,175,1176,[310,95,125,125,170,165,186],59,26);
 text(s,'T = C / f      CPI = C / N      IPC = N / C',52,562,1176,43,33,c.teal,true);
 text(s,'Time is converted at the 100 MHz design clock; reset / display / JTAG are excluded.',52,622,1176,32,24);
 text(s,'Compare the same task and input size; different programs are not a speed ranking.',52,660,1176,27,22,c.muted);
}
{
 const s=make('timing','Resources and routed timing','5.3');
 table(s,[['Scope in this routed build','LUT','FF','BRAM18'],['CPU core only','345','268','0'],['Application: core + memories + observations','548','579','2'],['Checker + page display + digit scan','166','224','0'],['Complete demo, including VIO / debug hub','1578','3341','2']],52,168,1176,[690,150,170,166],56,26);
 text(s,'10 ns target / 100 MHz',52,483,580,43,33,c.navy,true);
 text(s,'Setup +1.339 ns    Hold +0.082 ns',52,541,1176,44,35,c.green,true);
 text(s,'Current worst path: DM output → added checker. Internal paths remain timed.',52,603,1176,32,25);
 text(s,'0.124 W is a low-confidence estimate; no Fmax search or measured energy result.',52,652,1176,29,23,c.muted);
}
{
 const s=make('delivery','Delivered scope','6.1');
 const rows=[['ISA / design flow','Frozen ISA v1.5 and CPU v1.6 AC1'],['Architecture / interfaces','Same five-stage core, synchronous IM / DM, new passive board wrapper'],['Functional evidence','XSim regressions + live board checker + readable display + physical S1'],['Performance evidence','Cycles, CPI, IPC, converted time, stall costs, scoped resources and routed timing']];
 rows.forEach(([a,b],i)=>{const y=178+i*112;text(s,a,52,y,380,60,31,c.navy,true);text(s,b,470,y,758,88,29);if(i<3)line(s,52,y+94,1228,y+94,c.grid);});
 text(s,'Reproducible RTL / testbenches / scripts / raw evidence are included.',52,649,1176,32,26,c.teal,true);
}
{
 const s=make('coverage','What each evidence layer covers','A1');
 table(s,[['Item','New checksum board','Other evidence / limit'],['RF / load / store','35 WB; 16 loads; 8 stores','Other RF sources: regression'],['ADD / carry / overflow','ADD values and C/V checked','SUB / AND / OR: all_ops'],['Load-use behavior','16 stalls at exact cycles','Other roles: hazard suites'],['CMP / JZ / JUMP','Not in checksum','XSim + earlier five-program board'],['HALT / reset','HALT + physical S1 restart','In-flight reset: simulation'],['Illegal / range / age','Not in checksum','Independent fault cases: simulation'],['LEDs / digits','3 result pages seen on board','16 pages / 8 selects: XSim']],52,164,1176,[280,410,486],55,24);
 text(s,'Finite evidence with explicit coverage; no claim of exhaustive CPU verification.',52,658,1176,28,24,c.teal,true);
}
{
 const s=make('checks','Automatic checker and failure diagnosis','A2');
 table(s,[['Error bit','Meaning','Error bit','Meaning'],['0','Unexpected CPU fault','6','WB destination / data'],['1','Wrong stopping tag / PC','7','Store cycle / address / data'],['2','Wrong final RF shadow','8','Wrong stall cycle'],['3','Wrong flag update / state','9','Unexpected redirect'],['4','Wrong counts / premature stop','10','Watchdog timeout'],['5','WB order / cycle / qualification','11','Invalid-slot / post-stop side effect']],52,176,1176,[120,468,120,468],58,25);
 text(s,'Page 00: error mask (HEX)     Page 0C: first error cycle (DEC)',52,622,1176,36,28,c.teal,true);
 text(s,'PASS requires all selected-program checks. The checker never feeds CPU control.',52,665,1176,25,22,c.muted);
}
{
 const s=make('modes','Global running modes','3.3.2');
 block(s,'RUN\n000',65,312,210,100);
 block(s,'DRAIN_HALT\n001',465,200,280,100);
 block(s,'HALTED\n011 / halted=1',930,200,298,100);
 block(s,'DRAIN_FAULT\n010',465,430,280,100);
 block(s,'FAULTED\n100 / fault=1',930,430,298,100);
 line(s,275,362,350,362);line(s,350,362,350,250);line(s,350,250,465,250,c.teal,true);
 line(s,350,362,350,480);line(s,350,480,465,480,c.teal,true);
 line(s,745,250,930,250,c.teal,true);line(s,745,480,930,480,c.teal,true);
 text(s,'Qualified HALT\n(no fault)',405,145,435,53,25,c.teal,true);
 text(s,'Valid MEM / EX fault',385,390,445,33,25,c.orange,true);
 text(s,'D = 1',772,210,140,30,26,c.navy,true);text(s,'D = 1',772,440,140,30,26,c.navy,true);
 text(s,'Synchronous reset from any mode → RUN',52,566,1176,40,30,c.navy,true);
 text(s,'D: stop token at WB and pipeline empty next. Drain holds until D; terminal modes hold until reset.',52,619,1176,57,25,c.muted);
}
const waves=[['all_ops','微信图片_20261104164945_249_77.png'],['baseline','微信图片_20261104164653_248_77.png'],['loop','微信图片_20261104165039_252_77.png'],['memory_copy','微信图片_20261104165007_250_77.png'],['copy_checksum','微信图片_20261104165023_251_77.png']];
for(let i=0;i<waves.length;i++){
 const [name,file]=waves[i],s=make('wave_'+name,`XSim waveform: ${name}`,'A'+(i+4));
 const imagePath=path.join(root,'assets/waveforms',name+'.png');
 s.images.add({blob:new Uint8Array(await fs.readFile(imagePath)),contentType:'image/png',alt:`User-captured native XSim ${name} waveform; not a VIO hardware capture`,fit:'contain',position:{left:28,top:138,width:1224,height:516}});
 text(s,'Actual XSim screenshot. Value column follows the cursor; horizontal view may show only part of the run.',52,658,1176,27,21,c.muted);
 s.speakerNotes.text+='\nScreenshot source: '+imagePath+'\nUser-provided earlier XSim screenshot of the same frozen program. New runs independently reproduce the counts; this is not claimed to be a screenshot of the new execution. Raw new WDB/CSV/VCD evidence is indexed in material_evidence.json.';
}
await fs.writeFile(path.join(out,'authored_index.json'),JSON.stringify(index,null,2));
const draft=path.join(out,'new_slides_draft.pptx');await(await PresentationFile.exportPptx(p)).save(draft);
const tables=[2,3,4,5,7,8,10,11];
const final=path.join(out,'output','new_slides.pptx');
await finalizePresentation({workspaceDir:out,candidatePath:draft,finalPath:final,pythonExecutable:runtime+'/python/python.exe',integrityValidatorPath:skill+'/container_tools/inspect_presentation_package_integrity.py',layoutValidatorPath:skill+'/container_tools/inspect_presentation_layout_geometry.py',layoutArgs:['--expected-slide-size-emu','12192000,6858000',...tables.flatMap(n=>['--require-native-table-slide',String(n)])],explicitTotalSlideCount:17,requiredNativeTableOwnerSlides:tables,requiredNativeChartOwnerSlides:[6],materializeLiteralChartWorkbooks:true,fontPolicy:{basis:'design',families:['Arial']},verifyArtifactToolImport:true,receiptPath:path.join(out,'new_slides_validation.json')});
console.log('NEW_SLIDES_READY '+final);
