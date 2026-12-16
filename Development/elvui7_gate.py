"""Native7 compatibility gate; peer is a pinned CI checkout, never the game."""
from pathlib import Path
import json,sys,os,io,zipfile,subprocess
ROOT=Path(__file__).resolve().parents[1]
candidate=Path(os.environ['ELVUI7_CORE_PATH'])if os.environ.get('ELVUI7_CORE_PATH')else next((p for p in [ROOT.parent/'ElvUI',ROOT.parent/'_ElvUI7']if(p/'Development/own_widgets.py').exists()),None)
assert candidate and(candidate/'Development/own_widgets.py').is_file(),'Missing pinned Mortoize ElvUI7 CI peer'
sys.path.insert(0,str(candidate/'Development'))
from own_widgets import PATHS,probe,Lua51,LuaJIT
config=json.loads((ROOT/'release-manifest.json').read_text('utf-8-sig'));name=config.get('addon',ROOT.name)
counts={}
if name in PATHS:
 payload={src:(ROOT/src).read_bytes() for src in config['files'].values()}
 stream=io.BytesIO()
 with zipfile.ZipFile(stream,'w')as archive:
  for path,raw in payload.items():archive.writestr(path,raw)
 with zipfile.ZipFile(io.BytesIO(stream.getvalue()))as archive:
  for engine,rt in [('lua51',Lua51),('luajit21',LuaJIT)]:
   counts[engine]={'source':probe(rt,name,lambda p:(ROOT/p).read_text('utf-8-sig')),'installer':probe(rt,name,lambda p:archive.read(p).decode('utf-8-sig'))}
else:
 assert name in ['RoleUISync','MortoizeStabilityMonitor','DataStore-WOTLK']
 print('No removed native input widget constructor in this product; runtime routes use the cohort core.')
if name=='RoleUISync':
 subprocess.run([sys.executable,'-X','utf8','-B',str(ROOT/'Development/test_elvui7_transaction.py')],check=True,cwd=ROOT)
print(json.dumps({'product':name,'peer':str(candidate),'native_widgets':counts,'native_client_acceptance':False}))
