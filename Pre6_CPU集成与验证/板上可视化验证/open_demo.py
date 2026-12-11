"""Create a fresh editable checksum GUI project; opening never programs a board."""
from pathlib import Path
import os,subprocess,sys
from run_demo import run
ROOT=Path(__file__).resolve().parent
record=run('create')
import json
work=Path(json.loads((record/'result.json').read_text(encoding='utf-8'))['work'])
(work/'open.tcl').write_text('open_project {'+(work/'project/checksum_demo.xpr').as_posix()+'}\n',encoding='ascii')
(work/'open.cmd').write_text('@echo off\ncall "'+str(Path(os.environ.get('CPU_VIVADO_BIN',r'C:\AMDDesignTools\2025.2\Vivado\bin'))/'vivado.bat')+'" -mode gui -source open.tcl -log gui.log -nojournal\nexit /b %errorlevel%\n',encoding='utf-8')
print('GUI_PROJECT='+str(work/'project/checksum_demo.xpr'),flush=True)
subprocess.run([sys.executable,str(work/'desktop_launch.py'),r'C:\Windows\System32\cmd.exe','/d','/c',str(work/'open.cmd')],cwd=work,check=True)
