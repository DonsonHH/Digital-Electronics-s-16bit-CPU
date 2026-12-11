"""Reuse the existing nine-suite runner in a fresh private execution directory.

Only new evidence is archived here. No prior core receipt/document is replaced.
"""
from pathlib import Path
import hashlib,json,shutil,subprocess,sys,tempfile,uuid,datetime
ROOT=Path(__file__).resolve().parents[1]
CORE=ROOT.parents[1]/'CPU核心设计'
BASE=CORE/'Vivado'
sys.path.insert(0,str(BASE))
from verify_results import DRIVER_NAMES

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()

def run():
    work=Path(tempfile.mkdtemp(prefix='pre6_core_regression_'))
    dest=ROOT/'验证记录'/work.name;dest.mkdir(parents=True)
    record=dict(status='RUNNING',work=str(work),started_utc=datetime.datetime.now(datetime.timezone.utc).isoformat())
    def save():(dest/'result.json').write_text(json.dumps(record,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    save()
    try:
        for f in (BASE/'rtl').iterdir():
            if f.is_file():assert sha(f)==sha(ROOT.parent/'Vivado/rtl'/f.name),f.name
        shutil.copytree(BASE/'rtl',work/'rtl');shutil.copytree(BASE/'tb',work/'tb')
        shutil.copytree(CORE/'程序镜像',work/'programs')
        for n in DRIVER_NAMES:shutil.copy2(BASE/n,work/n)
        print('NINE_SUITE_START '+str(work),flush=True)
        completed=subprocess.run([sys.executable,'-B','-X','utf8',str(BASE/'execute_regression.py'),
                                  '--run',str(work),'--package',str(CORE.resolve()),
                                  '--vivado-bin',r'C:\AMDDesignTools\2025.2\Vivado\bin','--attempt-id',str(uuid.uuid4())],check=True,timeout=1200)
        r=json.loads((work/'verification_results.json').read_text(encoding='utf-8'))
        assert r['status']=='PASS' and r['new_xsim_execution'] and r['execution_binding']['native_subprocesses']==19
        record.update(status='PASS',source_verification_result_sha256=sha(work/'verification_results.json'))
    except BaseException as e:
        record.update(status='FAIL',error=str(e));raise
    finally:
        files=[]
        for p in work.rglob('*'):
            if not p.is_file() or any(x in p.parts for x in ('xsim.dir','.Xil')):continue
            target=dest/'files'/p.relative_to(work);target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(p.read_bytes());files.append(target)
        record['sha256']={str(p.relative_to(dest)):sha(p) for p in files}
        record['ended_utc']=datetime.datetime.now(datetime.timezone.utc).isoformat();save()
        print('NINE_SUITE_RECORD='+str(dest),flush=True)

if __name__=='__main__':run()
