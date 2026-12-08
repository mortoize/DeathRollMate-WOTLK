"""Cold locale/EC indexing never parses complete documentation bodies."""
from pathlib import Path
import json,unittest
from test_localization import runtime
ROOT=Path(__file__).resolve().parents[1]
CONFIG=json.loads((ROOT/'release-manifest.json').read_text('utf-8-sig'))
PRIVATE=CONFIG['addon']=='ElvUI_PlayerAlias'

def env(selection='enUS'):
 v=runtime(selection=selection);v.globals().L=v.globals().A.Locale if PRIVATE else v.globals().L
 return v
class LazyDocumentationTests(unittest.TestCase):
 def test_cold_index_and_ec_tree_do_not_load_guide_or_instantiate_other_catalogs(self):
  v=env();v.execute("""
   assert(not documentationLoads and L.guideState=='not-ready')
   assert(rawget(L.catalogs,'ruRU')==nil and rawget(L.catalogs,'zhTW')==nil)
   local id=L.guide.order[1];assert(rawget(L.guide.locales.enUS[id],'text')==nil)
  """)
  if PRIVATE:
   v.execute("local p=A.HelpPages(true);assert(p[1].title and not p[1].text)")
  else:
   v.execute("local opts=L:HelpOptions();assert(type(opts.args[L.guide.order[1]].name())=='string')")
  self.assertIsNone(v.globals().documentationLoads)
 def test_first_read_loads_once_and_all_ten_languages_keep_exact_chapter_text(self):
  v=env();v.execute("""
   assert(L:EnsureGuide()and documentationLoads==1 and L.guideState=='ready')
   for _,code in ipairs({'enUS','huHU','deDE','frFR','esES','esMX','ruRU','koKR','zhCN','zhTW'})do
    local id=L.guide.order[1];local p=L.guide.locales[code][id]
    assert(type(p.text)=='string'and #p.text>20)
    assert(L:EnsureGuide()and documentationLoads==1)
   end
  """)
  from localization import render,read_chapter
  for code in ['enUS','huHU','deDE','frFR','esES','esMX','ruRU','koKR','zhCN','zhTW']:
   id=v.globals().L.guide.order[1];title,body=read_chapter(ROOT/'docs'/code/(id+'.md'))
   self.assertEqual(v.globals().L.guide.locales[code][id].text,render(body))
 def test_combat_missing_disabled_and_retry_do_not_claim_ready_empty_help(self):
  v=env();load=v.globals().LoadAddOn;v.execute("combat=true;assert(not L:EnsureGuide()and not documentationLoads)")
  v.execute("combat=false")
  for reason in ['MISSING','DISABLED']:
   v.globals().LoadAddOn=lambda name:(False,reason)
   v.execute("L.guideState='not-ready';assert(not L:EnsureGuide()and L.guideState=='error')")
   id=v.globals().L.guide.order[1]
   self.assertIn(reason,v.globals().L.guide.locales.enUS[id].text)
   self.assertIsNone(v.eval("rawget(L.guide.locales.enUS[L.guide.order[1]],'text')"))
  v.globals().LoadAddOn=load;v.execute("L.guideState='not-ready';assert(L:EnsureGuide()and L.guideState=='ready')")
if __name__=='__main__':unittest.main()
