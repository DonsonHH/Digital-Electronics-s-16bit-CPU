"""Fresh native Vivado simulation/implementation; no hardware access here."""
from pathlib import Path
import argparse,datetime,hashlib,json,os,re,shutil,subprocess,sys,tempfile

ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'tools'))
from generate_reference import generate,digest

def run(mode,bins=None):
    reference=generate()
    work=Path(tempfile.mkdtemp(prefix='ees_checksum_demo_'))
    dest=ROOT/'验证记录'/work.name
    dest.mkdir(parents=True)
    record=dict(status='RUNNING',mode=mode,work=str(work),board_programmed=False,
                started_utc=datetime.datetime.now(datetime.timezone.utc).isoformat())
    def save(): (dest/'result.json').write_text(json.dumps(record,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    save()
    try:
        for group in ('rtl','tb','constraints','tools','data'):
            shutil.copytree(ROOT/group,work/group)
        for f in (ROOT.parent/'Vivado/rtl').iterdir():
            if f.suffix in ('.v','.sv'):
                assert digest(f)==reference['unchanged_rtl_sha256'][f.name]
                (work/'rtl'/f.name).write_bytes(f.read_bytes())
        record['inputs']={str(p.relative_to(work)):digest(p) for p in work.rglob('*') if p.is_file()}
        save()
        shutil.copy2(ROOT.parent/'Vivado/tools/desktop_launch.py',work/'desktop_launch.py')
        cmd=work/'run.cmd'
        bins=Path(bins or os.environ.get('CPU_VIVADO_BIN',r'C:\AMDDesignTools\2025.2\Vivado\bin'))
        if not (bins/'vivado.bat').is_file():raise FileNotFoundError('Set --vivado-bin or CPU_VIVADO_BIN to Vivado 2025.2/bin')
        cmd.write_text('@echo off\ncall "'+str(bins/'vivado.bat')+'" -mode batch -source tools/build.tcl -log vivado.log -nojournal -tclargs '+mode+'\nexit /b %errorlevel%\n',encoding='utf-8')
        print('DEMO_NATIVE_START '+str(work),flush=True)
        with (work/'console.log').open('wb') as out:
            result=subprocess.run([sys.executable,str(work/'desktop_launch.py'),r'C:\Windows\System32\cmd.exe','/d','/c',str(cmd)],cwd=work,
                                  env={**os.environ,'PYTHONUTF8':'1'},stdout=out,stderr=subprocess.STDOUT,timeout=2400)
        log=(work/'vivado.log').read_text(encoding='utf-8',errors='replace')
        record['exit_code']=result.returncode
        if result.returncode or re.search(r'(?m)^ERROR:|^CRITICAL WARNING:|^Fatal:|^DEMO_FLOW_FAILED=',log) or f'DEMO_FLOW_COMPLETE mode={mode}' not in log:
            raise RuntimeError('Native Vivado failed: '+str(work))
        marker='NEGATIVE_CHECKER_PASS' if mode=='negative' else 'DEMO_SIM_PASS cycles=55 completed=35 stalls=16 redirects=0 stores=8 pages=16 restarts=3'
        if mode=='display':marker='DISPLAY_PINS_PASS glyphs=16 digits=8'
        if mode!='create' and (marker not in log or '$finish called at time' not in log): raise RuntimeError('Missing real simulation completion')
        if mode=='full':
            m=re.search(r'DEMO_ROUTED_PASS setup=([\d.]+) hold=([\d.]+)',log)
            if not m or not (work/'reports/checksum_demo.bit').is_file():raise RuntimeError('Timing/bitstream gate missing')
            record['setup_ns'],record['hold_ns']=map(float,m.groups())
        for name,h in record['inputs'].items():
            if digest(work/name)!=h:raise RuntimeError('Input modified during run: '+name)
        record['status']='PASS'
    except BaseException as e:
        record['status']='FAIL';record['error']=str(e);raise
    finally:
        record['ended_utc']=datetime.datetime.now(datetime.timezone.utc).isoformat()
        paths=[]
        for p in work.rglob('*'):
            if not p.is_file() or any(s in p.parts for s in ('.Xil','xsim.dir')):continue
            if p.suffix in ('.log','.rpt','.csv','.vcd','.wdb','.bit','.ltx') or str(p.relative_to(work)) in record.get('inputs',{}):
                rel=p.relative_to(work);target=dest/'files'/rel;target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(p.read_bytes());paths.append(target)
        record['archived_sha256']={str(p.relative_to(dest)):digest(p) for p in paths}
        save();print('DEMO_RECORD='+str(dest),flush=True)
    print('DEMO_RUN_PASS '+mode,flush=True)
    return dest

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--mode',choices=('create','simulation','negative','display','full'),default='simulation')
    parser.add_argument('--vivado-bin',type=Path)
    args=parser.parse_args();run(args.mode,args.vivado_bin)
