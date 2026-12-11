"""Open this verified WDB and three layouts in a separate Vivado GUI."""
from pathlib import Path
from datetime import datetime
import os,subprocess,sys,shutil,xml.etree.ElementTree as E

root=Path(__file__).resolve().parent
cache=Path.home()/'Documents/CPU_Pre6/Waveforms'/('Viewer_'+datetime.now().strftime('%Y%m%d_%H%M%S_%f'))
cache.mkdir(parents=True)
for name in ['baseline.wdb','Baseline_Overview.wcfg','Baseline_C12_Branch.wcfg','Baseline_C9_LoadUse.wcfg','open_views.tcl']:
 shutil.copy2(root/name,cache/name)
for p in cache.glob('*.wcfg'):
 tree=E.parse(p);tree.find('.//db_ref').set('path',(cache/'baseline.wdb').as_posix());tree.write(p,encoding='UTF-8',xml_declaration=True)
vivado=Path(r'C:\AMDDesignTools\2025.2\Vivado\bin\vivado.bat')
if not vivado.is_file():
 located=shutil.which('vivado.bat')
 if not located:raise SystemExit('Vivado not found. Edit the Vivado path in open_waveforms.py.')
 vivado=Path(located)
batch=cache/'view.cmd'
batch.write_text('@echo off\ncall "'+str(vivado)+'" -mode gui -source open_views.tcl -log waveform_vivado.log -nojournal\nexit /b %errorlevel%\n',encoding='ascii')
env={k.upper():v for k,v in os.environ.items()}
install=vivado.parents[1]
env['PATH']=str(install/'bin/unwrapped/win64.o')+';'+str(install/'lib/win64.o')+';'+env.get('PATH','')
raise SystemExit(subprocess.call([sys.executable,str(root/'desktop_launch.py'),r'C:\Windows\System32\cmd.exe','/d','/c',str(batch)],cwd=cache,env=env))
