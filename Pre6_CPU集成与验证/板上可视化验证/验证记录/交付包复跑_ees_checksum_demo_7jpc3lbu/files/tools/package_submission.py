"""Make one self-contained Pre6 submission, excluding caches and unrelated history."""
from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
import hashlib,json,sys
ROOT=Path(__file__).resolve().parents[1]
P=ROOT.parent
COURSE=P.parent

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def package(output):
    selected={}
    def add(p,relative):
        if p.is_file():selected[str(Path('Pre6_提交包_20261104')/relative).replace('\\','/')]=p
    for name in ('Pre6_Group2_板上验证更新版.pptx','Pre6_英文讲稿与板上演示.docx','README.md'):
        add(P/name,Path(P.name)/name)
    for f in ROOT.rglob('*'):
        if f.is_file() and not any(x in f.parts for x in ('__pycache__','.Xil','xsim.dir')):
            add(f,Path(P.name)/f.relative_to(P))
    # The prior five-program source and only the five FRESH execution receipts.
    names={'pre6_r3_xay21quf','pre6_r3_y3cgysjt','pre6_r3__vtorq3q','pre6_r3_yzf_v8dj','pre6_r3_ygew7j4m'}
    base=P/'Vivado'
    for f in base.rglob('*'):
        rel=f.relative_to(base)
        if f.is_file() and '__pycache__' not in f.parts:
            if rel.parts[0]=='验证记录' and (len(rel.parts)<2 or rel.parts[1] not in names):continue
            add(f,Path(P.name)/'Vivado'/rel)
    # Minimum frozen dependency tree for the already-reviewed nine-suite and
    # independent48 replay entry points. No unrelated core archives or drafts.
    core=COURSE/'CPU核心设计'
    for folder in ('Vivado/rtl','Vivado/tb','Vivado/verification','程序镜像'):
        for f in (core/folder).rglob('*'):
            if f.is_file() and '__pycache__' not in f.parts:add(f,Path('CPU核心设计')/f.relative_to(core))
    for f in (core/'Vivado').iterdir():
        if f.is_file() and f.suffix in ('.py','.ps1','.tcl','.cmd'):add(f,Path('CPU核心设计/Vivado')/f.name)
    for f in (core/'验证记录/cpu_ac1_independent_8t62umfw').rglob('*'):
        if f.is_file() and '__pycache__' not in f.parts:add(f,Path('CPU核心设计')/f.relative_to(core))
    for name in ('01_CPU整体架构.svg','02_五级Datapath.svg'):
        add(core/'架构图'/name,Path('CPU核心设计/架构图')/name)
    add(core/'实验/WB_MEM候选比较.json',Path('CPU核心设计/实验/WB_MEM候选比较.json'))
    manifest={name:sha(f) for name,f in sorted(selected.items())}
    output.parent.mkdir(parents=True,exist_ok=True)
    with ZipFile(output,'w',ZIP_DEFLATED,compresslevel=6) as z:
        for name,f in sorted(selected.items()):z.write(f,name)
        z.writestr('Pre6_提交包_20261104/文件SHA256.json',json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
    with ZipFile(output) as z:
        assert z.testzip() is None
        for name,h in manifest.items():assert hashlib.sha256(z.read(name)).hexdigest()==h
    result=dict(status='PACKAGE_CRC_AND_ALL_PAYLOAD_HASHES_PASS',file_count=len(manifest),bytes=output.stat().st_size,sha256=sha(output))
    print(json.dumps(result,ensure_ascii=False))
    return result

if __name__=='__main__':package(Path(sys.argv[1]).resolve())
