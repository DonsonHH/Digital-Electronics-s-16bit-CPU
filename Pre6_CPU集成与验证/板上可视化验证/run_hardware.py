"""Use only a passing, hash-bound demo build on the explicitly confirmed EES-331."""
from pathlib import Path
import argparse,csv,datetime,json,os,re,shutil,subprocess,sys,tempfile
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'tools'))
from generate_reference import digest

def run(build,watch,observe=False):
    receipt=json.loads((build/'result.json').read_text(encoding='utf-8'))
    assert receipt['status']=='PASS' and receipt['mode']=='full'
    assert receipt['setup_ns']>=0 and receipt['hold_ns']>=0
    for relative,h in receipt['archived_sha256'].items():
        assert digest(build/relative)==h, relative
    work=Path(tempfile.mkdtemp(prefix='ees_checksum_hardware_'))
    dest=ROOT/'验证记录'/work.name;dest.mkdir(parents=True)
    record=dict(status='RUNNING',physical_board='EES-331',only_EES331_connected_user_confirmed=True,
                source_build=str(build.resolve()),source_receipt_sha256=digest(build/'result.json'),watch_physical_S1=watch,observe_only=observe,
                started_utc=datetime.datetime.now(datetime.timezone.utc).isoformat(),work=str(work))
    def save():(dest/'result.json').write_text(json.dumps(record,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    save()
    try:
        shutil.copy2(build/'files/reports/checksum_demo.bit',work/'program.bit')
        shutil.copy2(build/'files/reports/checksum_demo.ltx',work/'probes.ltx')
        shutil.copy2(ROOT/'tools/hardware.tcl',work/'hardware.tcl')
        shutil.copy2(ROOT.parent/'Vivado/tools/desktop_launch.py',work/'desktop_launch.py')
        ltx=json.loads((work/'probes.ltx').read_text())
        core=next(c for d in ltx['ltx_root']['ltx_data'] for c in d['debug_cores'] if c['type']=='VIO_V2')
        nets={p['name']:p['nets'][0]['name'] for p in core['pins']}
        env={**os.environ,'DEMO_CONFIRMED_BOARD':'EES-331','DEMO_TARGET':'localhost:3121/xilinx_tcf/Xilinx/1234-tulA',
             'DEMO_BIT':str(work/'program.bit'),'DEMO_LTX':str(work/'probes.ltx'),'DEMO_PROGRAM':str(int(not watch and not observe)),
             'DEMO_WATCH':str(int(watch)),'DEMO_OBSERVE':str(int(observe))}
        env.update({f'DEMO_{key}':nets[port] for key,port in [('STATE','probe_in0'),('PERF','probe_in1'),('CHECK','probe_in2'),('DISPLAY','probe_in3'),('RESET','probe_out0')]})
        (work/'run.cmd').write_text('@echo off\ncall "C:\\AMDDesignTools\\2025.2\\Vivado\\bin\\vivado.bat" -mode batch -source hardware.tcl -log hardware.log -nojournal\nexit /b %errorlevel%\n',encoding='ascii')
        print('DEMO_HW_START '+str(work),flush=True)
        with (work/'console.log').open('wb') as out:
            p=subprocess.run([sys.executable,str(work/'desktop_launch.py'),r'C:\Windows\System32\cmd.exe','/d','/c',str(work/'run.cmd')],cwd=work,env=env,stdout=out,stderr=subprocess.STDOUT,timeout=180)
        log=(work/'hardware.log').read_text(encoding='utf-8',errors='replace')
        if p.returncode or re.search(r'(?m)^ERROR:|^CRITICAL WARNING:|^DEMO_HW_FAILED=',log) or 'DEMO_HW_COMPLETE' not in log:
            raise RuntimeError('Hardware session did not complete: '+str(work))
        rows=list(csv.DictReader((work/'snapshots.tsv').open(),delimiter='\t'))
        decoded=[]
        for row in rows:
            s,perf,c,d=[int(row[k].replace('_',''),16) for k in ('state','perf','check','display')]
            result=dict(label=row['label'],timestamp_ms=int(row['timestamp_ms']),
                        build_id=f'{s>>192:016x}',rf=[(s>>(16*i))&65535 for i in range(4)],
                        ZCV=(s>>64)&7,halted=(s>>88)&1,fault=(s>>89)&1,
                        C=perf&0xffffffff,N=(perf>>32)&0xffffffff,S=(perf>>64)&0xffffffff,
                        R=(perf>>96)&0xffffffff,stores=(perf>>128)&0xffffffff,
                        done=c&1,passed=(c>>1)&1,reset=(c>>4)&1,errors=(c>>16)&65535,
                        page=(c>>8)&15,display=f'{d:08x}')
            assert result['build_id']=='43484b4453500001'
            decoded.append(result)
        stopped=[r for r in decoded if r['done'] and not r['reset']]
        assert stopped
        for r in stopped:
            assert r['passed']==1 and r['errors']==0 and r['halted']==1 and r['fault']==0, r
            assert [r[k] for k in ('C','N','S','R','stores')]==[55,35,16,0,8],r
            assert r['rf']==[0,0x1232,0,32] and r['ZCV']==0,r
        reset=[r for r in decoded if r['reset']]
        if not observe:assert reset and all(r['C']==0 and r['N']==0 and not r['done'] and not r['passed'] for r in reset)
        if watch:assert 'DEMO_PHYSICAL_S1_PASS' in log
        record.update(status='READ_ONLY_BOARD_OBSERVATION_PASS' if observe else 'PHYSICAL_S1_PASS' if watch else 'AUTO_START_AND_VIO_RESTART_BOARD_PASS',snapshots=decoded,
                      programmed=not watch and not observe,bit_sha256=digest(work/'program.bit'),ltx_sha256=digest(work/'probes.ltx'))
    except BaseException as e:
        record.update(status='FAIL',error=str(e));raise
    finally:
        for p in work.iterdir():
            if p.is_file():shutil.copy2(p,dest/p.name)
        record['ended_utc']=datetime.datetime.now(datetime.timezone.utc).isoformat()
        save();print('DEMO_HW_RECORD='+str(dest),flush=True)
    print(record['status'],flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--build',type=Path,required=True)
    p.add_argument('--watch-button',action='store_true')
    p.add_argument('--observe',action='store_true')
    p.add_argument('--confirmed-board',choices=['EES-331'],required=True)
    a=p.parse_args();assert not(a.watch_button and a.observe);run(a.build,a.watch_button,a.observe)
