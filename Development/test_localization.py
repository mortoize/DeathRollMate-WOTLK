"""Portable tests of shipped Lua 5.1 locale, bridge and EC behavior."""
import json,tempfile,unittest,shutil
from pathlib import Path
from lupa.lua51 import LuaRuntime
from localization import compile_files,LOCALES,render
ROOT=Path(__file__).resolve().parents[1]
CONFIG=json.loads((ROOT/'release-manifest.json').read_text('utf-8-sig'))
SOURCE=(ROOT/CONFIG['files'][CONFIG['main_toc']]).parent
CATALOG=json.loads((ROOT/'docs/messages.json').read_text('utf-8'))
ADDON=CATALOG['addon']

def runtime(client='enUS',selection=None,legacy=None):
 vm=LuaRuntime(unpack_returned_tuples=True);g=vm.globals();g.client=client
 vm.execute('''
 A={jobs={}};SlashCmdList={};frames={};printed={};combat=false
 RoleUISync=A;MortoizesRaidFails=A;MortoizeCarboniteRevisited=A;GRM335=A
 MortoizeStabilityMonitor=A;MortoizesRaidCooldowns=A;MortoizesAuctions=A
 MortoizesRaidHelper=A;MortoizesAutoFlood=A;MortoizesWhisperHelper=A;DataStore=A
 A.Favorites={};A.Spellbook={};A.Talents={};A.LocalizeText=function(v)return v end
 A.Language=function()return 'HU'end
 ElvUI={{InspectData=A,DeathRollMate=A,Options={type='group',name='ElvUI',args={}},Libs={}}}
 local E=ElvUI[1];E.data={}
 E.Libs.AceConfigRegistry={NotifyChange=function()end}
 E.Libs.AceConfigDialog={OpenFrames={},SelectGroup=function(_,...)selected={...}end}
 function E:MortoizeOpenOptions()self.toggles=(self.toggles or 0)+1;self.Libs.AceConfigDialog.OpenFrames.ElvUI={}end
 function LibStub()return nil end
 function GetLocale()return client end
 nativeGetLocale=GetLocale
 function GetRealmName()return 'Realm'end
 function UnitName()return 'Character'end
 function InCombatLockdown()return combat end
 DEFAULT_CHAT_FRAME={AddMessage=function(_,v)printed[#printed+1]=v end}
 function CreateFrame()
  local f={scripts={},events={}}
  function f:SetScript(k,v)self.scripts[k]=v end
  function f:RegisterEvent(k)self.events[k]=true end
  frames[#frames+1]=f;return f
 end
 function hooksecurefunc(object,key,callback)
  local old=object[key];object[key]=function(...)local result=old(...);callback(...);return result end
 end
 ''')
 load=vm.eval('function(s,n,a)return assert(loadstring(s,n))(n,a)end')
 def load_documentation(name):
  vm.execute('documentationLoads=(documentationLoads or 0)+1')
  path=SOURCE.parent/str(name)/'GuideData.lua'
  if not path.is_file():return False,'MISSING'
  vm.execute(path.read_text('utf-8-sig'));return True
 g.LoadAddOn=load_documentation
 for name in ['MortoizeLocale.lua','MortoizeMessages.lua','MortoizeGuide.lua']:
  load((SOURCE/name).read_text('utf-8-sig'),ADDON,g.A)
 L=g[ADDON+'_DocumentationLocale'];g.L=L
 if selection is not None:g[L.storageKey]=selection
 load((SOURCE/'MortoizeLocaleBridge.lua').read_text('utf-8-sig'),ADDON,g.A)
 if legacy is not None:L.legacySelection=vm.eval('function()return legacy end');g.legacy=legacy
 L.savedReady=True;L.InitializeSelection(L)
 return vm

class LocaleBehaviorTests(unittest.TestCase):
 def test_selected_class_names_preserve_native_dictionary_and_english_hungarian_terms(self):
  v=runtime('frFR');v.execute('LOCALIZED_CLASS_NAMES_MALE={WARRIOR="native sentinel"}')
  warrior={'enUS':'Warrior','huHU':'Warrior','deDE':'Krieger','frFR':'Guerrier','esES':'Guerrero','esMX':'Guerrero','ruRU':'Воин','koKR':'전사','zhCN':'战士','zhTW':'戰士'}
  for code,expected in warrior.items():
   v.globals().code=code;self.assertTrue(v.eval('L:SetSelection(code)'))
   self.assertEqual(v.eval('L:ClassName("WARRIOR")'),expected)
   self.assertEqual(v.eval('LOCALIZED_CLASS_NAMES_MALE.WARRIOR'),'native sentinel')
   self.assertEqual(v.eval('GetLocale()'),'frFR')
  v.eval('L:SetSelection("huHU")');self.assertEqual(v.eval('L:ClassName("DEATHKNIGHT")'),'Death Knight')
 def test_saved_locale_is_captured_before_legacy_defaults_are_created(self):
  for original,expected in [(None,'auto'),('hu','huHU'),('en','enUS')]:
   with self.subTest(original=original):
    v=runtime('ruRU');v.globals().original=original
    v.execute('''
    L.selectionReady=nil;L.savedReady=nil;_G[L.storageKey]=nil
    L.prepareLegacy=nil;L.legacyReady=nil
    legacyChoice=original;L.legacySelection=function()return legacyChoice end
    L.savedEvents.scripts.OnEvent(nil,'ADDON_LOADED',L.addon)
    legacyChoice='hu';L.events.scripts.OnEvent(nil,'ADDON_LOADED',L.addon)
    ''')
    self.assertEqual(v.eval('L:Selection()'),expected)
    self.assertEqual(v.eval('L:Language()'),'ruRU'if expected=='auto'else expected)
 def test_legacy_profile_selection_waits_for_its_database(self):
  v=runtime('deDE');v.execute('''
  L.selectionReady=nil;_G[L.storageKey]=nil;profileReady=false
  L.legacyReady=function()return profileReady end
  L.legacySelection=function()return 'hu'end
  before=L:Selection();beforeSaved=_G[L.storageKey]
  profileReady=true;L.events.scripts.OnEvent(nil,'PLAYER_LOGIN')
  ''')
  self.assertEqual(v.eval('before'),'auto');self.assertIsNone(v.eval('beforeSaved'))
  self.assertEqual(v.eval('L:Selection()'),'huHU')
  v.execute('profileReady=false;L.selectionReady=nil;_G[L.storageKey]="frFR"')
  self.assertEqual(v.eval('L:Selection()'),'frFR')
 def test_search_input_keeps_focus_colour_and_restores_pooled_state(self):
  for native in ['EditBox-ElvUI','EditBox']:
   with self.subTest(native=native):
    v=runtime();v.globals().nativeKind=native;v.execute('''
    local constructors={};local versions={[nativeKind]=1}
    local gui={};ElvUI[1].Libs.AceGUI=gui
    function gui:GetWidgetVersion(kind)return versions[kind]end
    function gui:RegisterWidgetType(kind,constructor,version)constructors[kind]=constructor;versions[kind]=version end
    function gui:Create(kind)
     if constructors[kind]then return constructors[kind]()end
     assert(kind==nativeKind);createdNative=kind
     local border={colour={.11,.22,.33,.44}}
     function border:GetBackdropBorderColor()return unpack(self.colour)end
     function border:SetBackdropBorderColor(...)self.colour={...}end
     local box={backdrop=border,scripts={},blink=0}
     function box:HookScript(event,fn)self.scripts[event]=fn end
     function box:GetBlinkSpeed()return self.blink end
     function box:SetBlinkSpeed(value)self.blink=value end
     function box:ClearFocus()self.scripts.OnEditFocusLost()end
     return{editbox=box,OnRelease=function(self)self.released=(self.released or 0)+1 end,
      SetDisabled=function(self,value)self.disabled=value end}
    end
    widget=gui:Create(L:InputControl());box=widget.editbox;border=box.backdrop
    box.scripts.OnEditFocusGained()
    focusColour=table.concat(border.colour,',');focusBlink=box.blink
    border:SetBackdropBorderColor(.5,.4,.3,.2)
    hoverColour=table.concat(border.colour,',')
    box.scripts.OnEditFocusLost();restoredColour=table.concat(border.colour,',');restoredBlink=box.blink
    box.scripts.OnEditFocusGained();widget:SetDisabled(true)
    disabledColour=table.concat(border.colour,',');disabledBlink=box.blink
    widget:SetDisabled(false);box.scripts.OnEditFocusGained();box.scripts.OnHide()
    hiddenColour=table.concat(border.colour,',')
    box.scripts.OnEditFocusGained();widget:OnRelease()
    ''')
    expected=','.join(str(x)for x in [.5,.4,.3,.2])
    self.assertEqual(v.eval('createdNative'),native)
    self.assertEqual(v.eval('focusColour'),v.eval('hoverColour'));self.assertEqual(v.eval('focusBlink'),.5)
    self.assertAlmostEqual(v.eval('tonumber(focusColour:match("^[^,]+"))'),118/255)
    for key in ['restoredColour','disabledColour','hiddenColour']:self.assertEqual(v.eval(key),expected)
    self.assertEqual(v.eval('restoredBlink'),0);self.assertEqual(v.eval('disabledBlink'),0)
    self.assertEqual(v.eval('table.concat(border.colour,",")'),expected)
    self.assertEqual(v.eval('widget.released'),1);self.assertFalse(v.eval('widget.disabled'))
 def test_early_source_reads_do_not_overwrite_unloaded_savedvariables(self):
  v=runtime();v.execute('''
  L.savedReady=nil;L.selectionReady=nil;_G[L.storageKey]=nil
  L.legacySelection=function()return 'hu'end
  early=L:Selection();earlySaved=_G[L.storageKey]
  L.events.scripts.OnEvent(nil,'ADDON_LOADED',L.addon)
  ''')
  self.assertEqual(v.eval('early'),'auto');self.assertIsNone(v.eval('earlySaved'))
  self.assertEqual(v.eval('L:Selection()'),'huHU')
 def test_malformed_legacy_store_does_not_break_locale_initialization(self):
  v=runtime('frFR');v.execute('''
  L.selectionReady=nil;_G[L.storageKey]=nil;legacyStore={schema=99,sentinel='preserve'}
  L.legacySelection=function()error('Malformed legacy language container')end
  L:InitializeSelection()
  ''')
  self.assertEqual(v.eval('L:Selection()'),'auto');self.assertEqual(v.eval('L:Language()'),'frFR')
  self.assertEqual(v.eval('legacyStore.schema'),99);self.assertEqual(v.eval('legacyStore.sentinel'),'preserve')
 def test_auto_follows_all_original_client_locales_and_enGB(self):
  for code in LOCALES+['enGB','itIT','ptBR']:
   with self.subTest(client=code):
    v=runtime(code);self.assertEqual(v.eval('L:Selection()'),'auto')
    self.assertEqual(v.eval('L:Language()'),code if code in LOCALES else'enUS')
    self.assertTrue(v.eval('GetLocale==nativeGetLocale'))
 def test_manual_choice_and_legacy_migration_survive_client_changes(self):
  for old,new in [('hu','huHU'),('HU','huHU'),('en','enUS'),('EN','enUS'),('enGB','enUS')]:
   v=runtime('deDE',legacy=old);self.assertEqual(v.eval('L:Selection()'),new)
  v=runtime('ruRU','frFR');v.globals().client='koKR'
  self.assertEqual(v.eval('L:Language()'),'frFR')
  self.assertTrue(v.eval('L:SetSelection("auto")'));self.assertEqual(v.eval('L:Language()'),'koKR')
 def test_invalid_selection_and_busy_guard_preserve_saved_choice(self):
  v=runtime('enUS','deDE');self.assertFalse(v.eval('L:SetSelection("ptBR")'))
  self.assertEqual(v.eval('L:Selection()'),'deDE')
  v.execute('L.canChange=function()return false end')
  self.assertFalse(v.eval('L:SetSelection("huHU")'));self.assertEqual(v.eval('L:Selection()'),'deDE')
 def test_standalone_language_command_works_without_elvui_and_obeys_combat(self):
  v=runtime();v.execute('ElvUI=nil;A.running=false;A.enabled=false')
  v.globals().command=ADDON+' language ruRU'
  v.execute('SlashCmdList.MORTOIZEDOCUMENTATION(command)')
  self.assertEqual(v.eval('L:Selection()'),'ruRU')
  v.execute('combat=true');v.globals().command=ADDON+' language huHU'
  v.execute('SlashCmdList.MORTOIZEDOCUMENTATION(command)')
  self.assertEqual(v.eval('L:Selection()'),'ruRU');self.assertFalse(v.eval('A.running'));self.assertFalse(v.eval('A.enabled'))
 def test_catalog_formats_and_missing_translation_falls_back_to_english(self):
  v=runtime('frFR');v.execute('L.catalogs.enUS.TEST="Player %s: %d";L.catalogs.frFR.TEST="Joueur %s : %d"')
  self.assertEqual(v.eval('L:TextID("TEST",nil,"Name",7)'),'Joueur Name : 7')
  v.execute('L.catalogs.frFR.TEST=nil')
  self.assertEqual(v.eval('L:TextID("TEST",nil,"Name",7)'),'Player Name: 7')
  v.execute('L.catalogs.frFR.TEST="%d %d"')
  self.assertEqual(v.eval('L:TextID("TEST",nil,"Name",7)'),'Player Name: 7')
 def test_selected_catalog_translates_exact_source_and_preserves_user_text(self):
  v=runtime('ruRU');m=CATALOG['messages']['LANGUAGE'];g=v.globals();g.source=m['enUS']
  self.assertEqual(v.eval('L:Source(source)'),m['ruRU'])
  self.assertEqual(v.eval('L:Source("Character-Realm: custom raid message")'),'Character-Realm: custom raid message')
  self.assertEqual(v.eval('L:Source("|Hitem:123:0|h[Custom item]|h")'),'|Hitem:123:0|h[Custom item]|h')
 def test_utf8_search_folds_hungarian_and_cyrillic_without_corrupting_cjk(self):
  v=runtime();g=v.globals()
  for value,query in [('Árvíztűrő tükörfúrógép','arvizturo'),('ПРОВЕРКА','проверка'),('装备搜索','装备'),('한국어 검색','한국어')]:
   g.value=value;g.query=query;self.assertTrue(v.eval('L:Contains(value,query)'))
  g.value='简体中文';self.assertEqual(v.eval('L:Fold(value)'),'简体中文')
 def test_every_locale_contains_the_same_complete_ordered_guide(self):
  index=json.loads((ROOT/'docs/guide-index.json').read_text('utf-8'));ids=[p['id']for p in index['chapters']]
  v=runtime();g=v.globals()
  for code in LOCALES:
   g.code=code;pages=v.eval('L:Pages(code)')
   self.assertEqual([p.id for _,p in pages.items()],ids)
   for _,p in pages.items():
    text=(ROOT/'docs'/code/(p.id+'.md')).read_text('utf-8').strip();title,body=text.split('\n',1)
    self.assertEqual(p.title,title[2:]);self.assertEqual(p.text,render(body.strip()))
 def test_ec_parent_leaf_language_and_search_share_reader(self):
  v=runtime('deDE');v.execute('''
  ElvUI[1].Options.args[L.rootKey]={type='group',name='Addon',args={}}
  L:InstallOptions();root=ElvUI[1].Options.args[L.rootKey].args[L.helpKey]
  id=L.guide.order[1];leaf=root.args[id]
  ''')
  self.assertEqual(v.eval('root.type'),'group');self.assertEqual(v.eval('root.childGroups'),'tree')
  self.assertEqual(v.eval('leaf.args.reading.args.language.get()'),'auto')
  v.execute('leaf.args.reading.args.language.set(nil,"huHU")')
  self.assertEqual(v.eval('root.args.reading.args.language.get()'),'huHU')
  self.assertEqual(v.eval('leaf.args.guide.args.content.name()'),v.eval('L:HelpText(id)'))
  v.execute('root.args.reading.args.search.set(nil,"zz_missing_phrase_123")')
  self.assertEqual(v.eval('leaf.args.guide.args.content.name()'),v.eval('L:TextID("NO_MATCHES")'))
  v.execute('root.args.reading.args.search.set(nil,"")')
  self.assertIn(v.eval('L:Pages()[1].text'),v.eval('leaf.args.guide.args.content.name()'))
 def test_ec_reader_keeps_every_paragraph_of_the_selected_markdown(self):
  index=json.loads((ROOT/'docs/guide-index.json').read_text('utf-8'))
  for code in LOCALES:
   v=runtime(code);v.execute('ElvUI[1].Options.args[L.rootKey]={type="group",name="Addon",args={}};L:InstallOptions()')
   for chapter in index['chapters']:
    with self.subTest(locale=code,chapter=chapter['id']):
     title,body=(ROOT/'docs'/code/(chapter['id']+'.md')).read_text('utf-8').strip().split('\n',1)
     expected='|cffd7b56d'+title[2:]+'|r\n\n'+render(body.strip())
     v.globals().id=chapter['id']
     self.assertEqual(v.eval('ElvUI[1].Options.args[L.rootKey].args[L.helpKey].args[id].args.guide.args.content.name()'),expected)
 def test_help_defers_in_combat_and_does_not_close_open_ec(self):
  v=runtime();v.execute('ElvUI[1].Options.args[L.rootKey]={type="group",name="Addon",args={}};combat=true')
  self.assertFalse(v.eval('L:OpenHelp()'));self.assertIsNone(v.eval('ElvUI[1].toggles'))
  v.execute('combat=false;L.events.scripts.OnEvent(nil,"PLAYER_REGEN_ENABLED")')
  self.assertEqual(v.eval('ElvUI[1].toggles'),1)
  self.assertTrue(v.eval('L:OpenHelp(L.guide.order[1])'));self.assertEqual(v.eval('ElvUI[1].toggles'),1)
  self.assertEqual(v.eval('selected[2]'),v.eval('L.rootKey'));self.assertEqual(v.eval('selected[4]'),v.eval('L.guide.order[1]'))
 def test_legacy_chapter_numbers_skip_added_installation_and_language_pages(self):
  v=runtime();v.execute('''
  expected=nil;for _,id in ipairs(L.guide.order)do if id~='installation'and id~='localization'then expected=id;break end end
  ''')
  self.assertEqual(v.eval('L:ResolveTopic(1,true)'),v.eval('expected'))
  self.assertEqual(v.eval('L:ResolveTopic("topic1",true)'),v.eval('expected'))
  self.assertEqual(v.eval('L:ResolveTopic("localization",true)'),'localization')
 def test_standalone_help_has_no_required_elvui_and_starts_no_action(self):
  v=runtime();v.execute('ElvUI=nil;A.running=false;A.enabled=false')
  self.assertFalse(v.eval('L:OpenHelp()'));self.assertFalse(v.eval('A.running'));self.assertFalse(v.eval('A.enabled'))
  self.assertEqual(v.eval('#printed'),1)
 def test_static_option_captions_refresh_without_changing_internal_keys(self):
  v=runtime('deDE');v.execute('record=L:StaticLabel({N="Language",V="native_key",F="native_handler"})')
  self.assertEqual(v.eval('L:Source(record.N)'),CATALOG['messages']['LANGUAGE']['deDE'])
  self.assertTrue(v.eval('L:SetSelection("huHU")'))
  self.assertEqual(v.eval('L:Source(record.N)'),CATALOG['messages']['LANGUAGE']['huHU'])
  self.assertEqual(v.eval('record.N'),'Language')
  self.assertEqual(v.eval('record.V'),'native_key');self.assertEqual(v.eval('record.F'),'native_handler')
 def test_existing_hungarian_context_and_english_game_terms_are_preserved(self):
  v=runtime('huHU')
  self.assertEqual(v.eval('L:Text("Apply","Alkalmazás")'),'Alkalmazás')
  self.assertEqual(v.eval('L:Text("Apply","Átvétel")'),'Átvétel')
  for en,hu in [('Warrior','Harcos'),('Stormwind','Viharvárad'),('Ranged','Távolsági')]:
   v.globals().en=en;v.globals().hu=hu;self.assertEqual(v.eval('L:Text(en,hu)'),en)
 def test_ec_does_not_translate_computed_player_titles_matching_a_caption(self):
  v=runtime('ruRU');v.execute('''
  root={type='group',name='Language',args={player={type='group',name='Language',args={}}}}
  L:ConfigureOptions(root)
  ''')
  self.assertEqual(v.eval('root.name'),'Language');self.assertEqual(v.eval('root.args.player.name'),'Language')

class DocumentationCompilerTests(unittest.TestCase):
 def test_compiler_preserves_complete_markdown_and_stable_chapter_identity(self):
  with tempfile.TemporaryDirectory()as d:
   root=Path(d);shutil.copytree(ROOT/'docs',root/'docs')
   index=json.loads((root/'docs/guide-index.json').read_text('utf-8'));id=index['chapters'][0]['id']
   (root/'docs/enUS'/(id+'.md')).write_text('# Exact title\n\n## Section\n\nFirst paragraph: 100% complete.\n\nA **bold** name and `code`.\n\n[Source](https://example.test/a)\n\n- first\n- second\n','utf-8')
   vm=LuaRuntime(unpack_returned_tuples=True);vm.globals()[ADDON+'_DocumentationLocale']=vm.table()
   vm.execute(compile_files(root)['MortoizeGuide.lua'])
   vm.execute(compile_files(root)['../'+ADDON+'_Documentation/GuideData.lua'])
   guide=vm.globals()[ADDON+'_DocumentationLocale'].guide
   self.assertEqual(guide.order[1],id)
   self.assertEqual(guide.locales.enUS[id].title,'Exact title')
   self.assertEqual(guide.locales.enUS[id].text,'|cffd7b56dSection|r\n\nFirst paragraph: 100% complete.\n\nA bold name and code.\n\nSource (https://example.test/a)\n\n- first\n- second')
 def test_generated_lua_is_current_and_compilation_is_offline(self):
  for name,text in compile_files(ROOT).items():self.assertEqual((SOURCE/name).read_text('utf-8'),text)
 def test_missing_chapter_and_format_change_are_rejected(self):
  with tempfile.TemporaryDirectory()as d:
   root=Path(d);shutil.copytree(ROOT/'docs',root/'docs')
   index=json.loads((root/'docs/guide-index.json').read_text('utf-8'));p=root/'docs/ruRU'/(index['chapters'][0]['id']+'.md');p.unlink()
   with self.assertRaises((ValueError,FileNotFoundError)):compile_files(root)
   shutil.copyfile(ROOT/'docs/ruRU'/p.name,p)
   file=root/'docs/messages.json';data=json.loads(file.read_text('utf-8'));data['messages']['LANGUAGE']['frFR']='%d';file.write_text(json.dumps(data),'utf-8')
   with self.assertRaisesRegex(ValueError,'format placeholders'):compile_files(root)

if __name__=='__main__':unittest.main()
