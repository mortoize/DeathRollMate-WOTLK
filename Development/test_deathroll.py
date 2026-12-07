"""Current 2.1.0 tests. --native also loads the installed WotLK ElvUI bodies."""
from pathlib import Path
import argparse,contextlib,hashlib,io,json,sys,zipfile
sys.path.insert(0,str(Path(__file__).parent/'Implementation20261129'))
from runtime import ROOT,SOURCE,HERE,LuaRuntime
from domain_tests import run as domain
from network_tests import run as network
from performance_tests import run as performance
VERSION=json.loads((ROOT/'release-manifest.json').read_text('utf-8-sig'))['version']

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--native',action='store_true');args=parser.parse_args()
    live=Path(r'E:\world of warcraft 3.3.5a hd\Interface\AddOns\DeathRollMate')
    def live_snapshot():return {str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in live.rglob('*') if p.is_file()}
    live_before=live_snapshot() if args.native else {}
    with contextlib.redirect_stdout(io.StringIO()):
        checks=domain()+network();perf,measurements=performance(args.native);checks+=perf
        native={}
        if args.native:
            from ui_tests import run as ui
            from options_tests import run as options
            from scroll_tests import run as scroll
            from native_flow_tests import run as flow
            native={'ui':ui()[2],'options':options(),'framexml_scroll':scroll(),'two_client_native_flow':flow()}
            sys.path.insert(0,str(ROOT/'Development/Fix210Beta2'))
            from mover_tests import run as movers
            native['cold_mover_regression']=len(movers())
            sys.path.insert(0,str(ROOT/'Development/Fix210Beta3'))
            from window_tests import run as windows
            native['window_overlap_regression']=windows()
    def check(label,v):
        assert v,label
        checks.append({'test':label,'passed':True})
    vm=LuaRuntime();compiler=vm.eval('function(s,n)local f,e=loadstring(s,n);assert(f,e);return true end')
    toc=(SOURCE/'DeathRollMate.toc').read_text('utf8')
    files=[s.strip() for s in toc.splitlines() if s.strip().endswith('.lua')]
    for name in files:
        check('Lua 5.1 compile: '+name,compiler((SOURCE/name).read_text('utf-8-sig'),'@'+name))
        check('Case-exact TOC reference: '+name,name in [p.name for p in SOURCE.iterdir()])
    check('Original client interface and addon identity','## Interface: 30300' in toc and '## SavedVariables: DeathRollMateDB' in toc and '## Dependencies: ElvUI' in toc)
    check('Current TOC version','## Version: '+VERSION in toc)
    check('No runtime Unicode arrows',all(not any('\u2190'<=c<='\u21ff' for c in (SOURCE/n).read_text('utf8')) for n in files))
    tga=(SOURCE/'Media/DiceMinimap.tga').read_bytes()
    check('Full uncompressed 32px RGBA minimap asset',tga[2]==2 and tga[12:18]==bytes((32,0,32,0,32,8)))
    live_evidence={}
    if args.native:
        after=live_snapshot();live_evidence={p:after.get(p)==h for p,h in live_before.items()}
        check('Currently installed live addon files remain unchanged during validation',bool(live_before) and after==live_before)
    result={'version':VERSION,'date':'2026-11-29','runtime':'Lua 5.1 via Lupa','passed':len(checks)+sum(native.values()),'checks':checks,'native_checks':native,
        'mock_performance_measurements':measurements,'live_client_tested':False,'live_deployment_performed':False,'scope':'Domain clients use WoW API mocks. Native suites execute installed ElvUI/AceGUI/AceConfig and cached original FrameXML bodies over C API models; no Blizzard renderer, taint, real network or FPS proof.',
        'lua_sha256':{n:hashlib.sha256((SOURCE/n).read_bytes()).hexdigest() for n in files},'live_files_unchanged':live_evidence}
    filename='TEST_RESULTS.json' if args.native else 'PORTABLE_TEST_RESULTS.json'
    data=json.dumps(result,ensure_ascii=False,indent=2)+'\n';(ROOT/'Development'/filename).write_text(data,encoding='utf8')
    if args.native:(SOURCE/filename).write_text(data,encoding='utf8')
    print(json.dumps({k:result[k] for k in ('version','passed','native_checks','live_client_tested')},indent=2))

if __name__=='__main__':main()
