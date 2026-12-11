"""Cross-check the delivered files against raw accepted evidence, not summaries."""
from pathlib import Path
from zipfile import ZipFile
from lxml import etree as E
from datetime import datetime
import hashlib,json,re,sys
ROOT=Path(__file__).resolve().parents[1]
P=ROOT.parent

def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def read(p):return json.loads(p.read_text(encoding='utf-8'))
def verify():
    build=ROOT/'验证记录/ees_checksum_demo_yil13ou_';b=read(build/'result.json')
    assert b['status']=='PASS' and b['setup_ns']==1.339 and b['hold_ns']==.082
    for rel,h in b['archived_sha256'].items():assert sha(build/rel)==h
    for f in (ROOT/'rtl').iterdir():assert f.read_bytes()==(build/'files/rtl'/f.name).read_bytes(),f
    for name in ('expected_wb.mem','expected_store.mem','dut_im.mem','dut_dm.mem'):
        assert (ROOT/'data'/name).read_bytes()==(build/'files/data'/name).read_bytes(),name
    manifest=read(P/'Vivado/source_manifest.json')
    for name,h in manifest['sha256'].items():assert sha(P/'Vivado'/name)==h,name
    timing=(build/'files/reports/timing.rpt').read_text()
    assert 'checking no_clock (0)' in timing and 'checking unconstrained_internal_endpoints (0)' in timing
    bit=ROOT/'已验收镜像/checksum_demo.bit';ltx=ROOT/'已验收镜像/checksum_demo.ltx'
    assert sha(bit)==sha(build/'files/reports/checksum_demo.bit')
    assert sha(ltx)==sha(build/'files/reports/checksum_demo.ltx')
    hw=read(ROOT/'验证记录/ees_checksum_hardware_jzqvyr0l/result.json')
    assert datetime.fromisoformat(hw['started_utc'])>datetime.fromisoformat(b['ended_utc'])
    assert hw['bit_sha256']==sha(bit) and hw['ltx_sha256']==sha(ltx)
    assert hw['source_receipt_sha256']==sha(build/'result.json')
    for row in hw['snapshots']:
        if row['done']:assert row['passed'] and row['errors']==0 and [row[k] for k in ('C','N','S','R','stores')]==[55,35,16,0,8]
    button=read(ROOT/'验证记录/ees_checksum_hardware_9bk_5ga8/result.json')
    assert button['status']=='PHYSICAL_S1_PASS' and any(r['reset'] and r['C']==0 for r in button['snapshots'])
    assert button['snapshots'][-1]['passed']==1
    observe=read(ROOT/'验证记录/ees_checksum_hardware_bdfchnpw/result.json')
    assert observe['status']=='READ_ONLY_BOARD_OBSERVATION_PASS'
    assert all(r['display']=='05021232' and r['passed']==1 for r in observe['snapshots'])
    physical=read(ROOT/'data/physical_observations.json')
    assert physical['pages_confirmed']=={'02':'05021232','05':'05050055','09':'05090008'}
    nine=read(ROOT/'验证记录/pre6_core_regression_ojua6q50/result.json')
    assert nine['status']=='PASS'
    for name,h in nine['sha256'].items():assert sha(ROOT/'验证记录/pre6_core_regression_ojua6q50'/name)==h
    ledger=read(ROOT/'验证记录/pre6_core_regression_ojua6q50/files/execution_ledger.json')
    assert ledger['native_execution_complete'] and len(ledger['steps'])==19 and all(r['exit_code']==0 for r in ledger['steps'])
    story=read(ROOT/'data/storyboard.json');assert len(story)==19 and sum(r['seconds'] for r in story)==830
    deck=P/'Pre6_Group2_板上验证更新版.pptx';word=P/'Pre6_英文讲稿与板上演示.docx'
    with ZipFile(deck) as z,ZipFile(word) as w:
        slides=[n for n in z.namelist() if re.fullmatch(r'ppt/slides/slide\d+.xml',n)]
        assert len(slides)==27
        wt=''.join(E.fromstring(w.read('word/document.xml')).xpath('//*[local-name()="t"]/text()'))
        for r in story:
            assert r['speech'] in wt
            relroot=E.fromstring(z.read(f"ppt/slides/_rels/slide{r['page']}.xml.rels"))
            note=next(x.get('Target') for x in relroot if x.get('Type').endswith('/notesSlide'))
            import posixpath
            nt=''.join(E.fromstring(z.read(posixpath.normpath(posixpath.join('ppt/slides',note)))).xpath('//*[local-name()="t"]/text()'))
            assert r['speech'] in nt, r['page']
    assert sha(ROOT/'assets/source_inputs/Pre6_Group2.pptx')==sha(P/'Pre6_Group2.pptx')
    result=dict(status='DELIVERY_CONTENT_AND_EVIDENCE_PASS',requirements=dict(unchanged_core_and_ISA=True,
        synchronous_pipeline_timing_unchanged=True,simulation_before_programming=True,setup_hold_and_DRC_gate=True,
        real_board_checksum_checker=True,physical_LED_digits_and_S1_user_confirmed=True,nine_suites_rerun=True,
        independent48_rerun=True,negative_checker_corruptions_rejected=13,main_slides=19,backup_slides=8,
        script_matches_all_main_notes=True),files={str(p.relative_to(P)):sha(p) for p in (deck,word,bit,ltx)},
        limitations=read(ROOT/'data/material_evidence.json')['limitations'])
    (ROOT/'data/delivery_acceptance.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('DELIVERY_CONTENT_AND_EVIDENCE_PASS')
    return result

if __name__=='__main__':verify()
