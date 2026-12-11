"""Build a compact evidence index and measured/derived performance definitions."""
from pathlib import Path
import json,re
from generate_reference import digest

ROOT=Path(__file__).resolve().parents[1]
P=ROOT.parent

def read(p):return json.loads(p.read_text(encoding='utf-8'))

def collect():
    records=ROOT/'验证记录'
    names=dict(simulation='ees_checksum_demo_d_r9pni6',negative='ees_checksum_demo__9k9xxn1',
               display='ees_checksum_demo_dp_h6azn',implementation='ees_checksum_demo_yil13ou_',
               hardware='ees_checksum_hardware_jzqvyr0l',button='ees_checksum_hardware_9bk_5ga8')
    data={}
    for kind,name in names.items():
        path=records/name/'result.json';r=read(path)
        assert r['status'] in ('PASS','AUTO_START_AND_VIO_RESTART_BOARD_PASS','PHYSICAL_S1_PASS'),(kind,r['status'])
        for relative,h in r.get('archived_sha256',{}).items():assert digest(path.parent/relative)==h
        data[kind]=dict(record=str(path.relative_to(P)),sha256=digest(path),status=r['status'])
    impl=read(records/names['implementation']/'result.json')
    util=(records/names['implementation']/'files/reports/utilization.rpt').read_text()
    area=[]
    for module in ('(top)','checksum_demo','ees331_application','cpu_system','datapath_core','checksum_checker','checksum_display','ees331_sevenseg','demo_vio'):
        row=next(line for line in util.splitlines() if len(line.split('|'))>3 and line.split('|')[2].strip()==module)
        cols=[c.strip() for c in row.split('|')[1:-1]]
        area.append(dict(module=module,LUT=int(cols[2]),FF=int(cols[6]),BRAM18=int(cols[8]),DSP=int(cols[9])))
    fresh=dict(all_ops='pre6_r3_xay21quf',baseline='pre6_r3_y3cgysjt',loop='pre6_r3__vtorq3q',
               memory_copy='pre6_r3_yzf_v8dj',copy_checksum='pre6_r3_ygew7j4m')
    program_rows=[]
    for name,run in fresh.items():
        path=P/'Vivado/验证记录'/run/'result.json';r=read(path)
        assert r['status']=='PASS' and r['new_XSim_execution']
        a=r['actual'];c,n,s,b=[a[k] for k in ('C','N','S','R')]
        assert c==n+4+s+2*b
        program_rows.append(dict(program=name,C=c,N=n,S=s,R=b,stores=a['stores'],CPI=c/n,IPC=n/c,
            time_ns_at_100MHz=c*10,data_stall_pct=100*s/c,redirect_overhead_pct=200*b/c,
            fixed_overhead_pct=400/c,record=str(path.relative_to(P)),record_sha256=digest(path)))
    hw=read(records/names['hardware']/'result.json')
    button=read(records/names['button']/'result.json')
    assert hw['source_receipt_sha256']==digest(records/names['implementation']/'result.json')
    assert button['source_receipt_sha256']==hw['source_receipt_sha256']
    assert hw['bit_sha256']==digest(records/names['implementation']/'files/reports/checksum_demo.bit')
    button_rows=button['snapshots']
    summary=[button_rows[0],next(r for r in button_rows if r['reset']),button_rows[-1]]
    result=dict(CPU='v1.6 AC1',ISA='v1.5',part='xc7z020clg484-1',tool='Vivado 2025.2',
                core_and_memory_RTL_changed=False,pipeline_timing_changed=False,
                records=data,programs=program_rows,area=area,setup_ns=impl['setup_ns'],hold_ns=impl['hold_ns'],
                bit_sha256=hw['bit_sha256'],reference=read(ROOT/'data/reference.json'),
                hardware_final=hw['snapshots'][-1],button_samples=summary,
                power_estimate_W=.124,power_confidence='Low',power_simulation_activity_file=None,
                measured_frequency_Hz=None,clock_design_basis_Hz=100000000,
                hardware_checker_scope='One fixed checksum image; 35 ordered WB events with cycles, 8 stores with cycles, 16 load values, 16 exact stalls; all final RF shadows, flags, stop and counts',
                limitations=['Not exhaustive CPU verification','Other four programs freshly rerun in XSim; prior board receipts remain historical',
                             'Instruction image is fixed checksum; DIP changes display page only',
                             'No external DDR/cache, no Fmax search, no measured power or wall-clock timer',
                             'RF display is a committed-write shadow, not an independent RF read port'])
    regression=records/'pre6_core_regression_ojua6q50/result.json'
    nine=read(regression);assert nine['status']=='PASS'
    for relative,h in nine['sha256'].items():assert digest(regression.parent/relative)==h
    independent=P.parent/'CPU核心设计/验证记录/cpu_ac1_independent_8t62umfw/independent_result.json'
    ind=read(independent);assert ind['status']=='PASS' and ind['native_execution_complete']
    result['broader_fresh_XSim']={'nine_suites':str(regression.relative_to(P)),'nine_suites_sha256':digest(regression),
        'independent48':str(independent),'independent48_sha256':digest(independent),
        'scope':'48 distinct cases; 10 reset reruns; 58 result rows; not board cases'}
    result['physical_observations']=read(ROOT/'data/physical_observations.json')
    (ROOT/'data/material_evidence.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('MATERIAL_EVIDENCE_PASS: five fresh XSim programs; current demo PnR, VIO and physical S1')
    return result

if __name__=='__main__':collect()
