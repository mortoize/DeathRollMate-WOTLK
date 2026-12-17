"""Actual addon route consumer -> current core -> native option reader.
Recording widgets verify routes, never native pixels or the full product UI.
"""
from pathlib import Path
import importlib.util,json,os,unittest
ROOT=Path(__file__).resolve().parents[1]
CORE=Path(os.environ['ELVUI7_CORE_PATH']) if os.environ.get('ELVUI7_CORE_PATH') else next((p for p in [ROOT.parent/'ElvUI',ROOT.parent/'_ElvUI7'] if (p/'Development/test_options_navigation.py').exists()),None)
assert CORE is not None, 'Missing reviewed optionsNavigation core peer'
spec=importlib.util.spec_from_file_location('owned_options_core',CORE/'Development/test_options_navigation.py')
core=importlib.util.module_from_spec(spec);spec.loader.exec_module(core)
class OwnOptionsNavigation(unittest.TestCase):
 def test_actual_owned_consumers_native_fallback_and_recovery(self):
  sources=[]
  for p in (ROOT/'Source').rglob('*.lua'):
   text=p.read_text('utf-8-sig',errors='replace')
   marker='-- End owned options route adapter.'
   if marker in text:sources.append((p,text.split(marker,1)[0]))
  self.assertTrue(sources)
  for engine in [core.Lua51,core.LuaJIT]:
   for path,source in sources:
    with self.subTest(engine=engine,file=str(path.relative_to(ROOT))):
     vm=core.load(engine)
     consumer=vm.execute(source+'\n return MortoizeSelectGroup')
     vm.globals().Consumer=consumer
     vm.execute("""
      local dialog=E.Libs.AceConfigDialog
      assert(Consumer(dialog,'ElvUI','product','workshop','tips'));RenderOptions()
      assert(Created('TreeGroup','product') and Created('Label','product,workshop,tips,text'))
      local owner=E.Mortoize;E.Mortoize=nil
      Consumer(dialog,'ElvUI','product','help','start');RenderOptions()
      assert(Created('Label','product,help,start,text'))
      E.Mortoize={SelectOptionsPath=false}
      Consumer(dialog,'ElvUI','product','general');RenderOptions()
      assert(Created('Label','product,general,text'))
      E.Mortoize=owner
      assert(Consumer(dialog,'ElvUI','product','help','start'));RenderOptions()
      assert(Created('TreeGroup','product') and Created('Label','product,help,start,text'))
      combat=true;assert(not Consumer(dialog,'ElvUI','product','general'));combat=false
      assert(E.Mortoize.pendingOptions[1]=='product')
     """)
if __name__=='__main__':unittest.main()
