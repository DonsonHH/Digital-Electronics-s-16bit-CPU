"""Use versioned document inputs with the repository's validated execution context."""
from pathlib import Path
import runpy,sys

if len(sys.argv)<4 or sys.argv[2] not in ('build','validate'):
    raise SystemExit('rebuild_word.py <repository> build|validate <existing compiler/checker arguments>')
repo=Path(sys.argv[1]).resolve();source=repo/'CPU核心设计/文档源'
assert (repo/'.git').exists() and source.is_dir()
local=Path(__file__).resolve().parent/'word_sources'
for helper in ('source_validation.py','document_content.py'):
    assert (source/helper).read_bytes()==(local/helper).read_bytes(),'Repository helper differs from reviewed source: '+helper
sys.path.insert(0,str(source))
import source_validation,document_content
assert source_validation.ROOT==repo
action='build_core_document.py' if sys.argv[2]=='build' else 'validate_document.py'
sys.argv=[str(local/action)]+sys.argv[3:]
runpy.run_path(str(local/action),run_name='__main__')
