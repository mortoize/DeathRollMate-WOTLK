"""Actual locale routes plus compiler/cache-regression controls, in both VMs."""
from pathlib import Path
import copy,json,os,re,unittest,zipfile
from unittest.mock import patch
from lupa import lua51,luajit21
import localization
from hungarian_review import load_policy,validate_catalog

ROOT=Path(__file__).resolve().parents[1]
CONFIG=json.loads((ROOT/'release-manifest.json').read_text(encoding='utf-8-sig'))
CATALOG=json.loads((ROOT/'docs/messages.json').read_text(encoding='utf-8'))
POLICY=load_policy(ROOT)
SOURCE=(ROOT/CONFIG['files'][CONFIG['main_toc']]).parent
MODELS=(('Lua51',lua51),('LuaJIT',luajit21))

def runtime(model):
    vm=model.LuaRuntime(unpack_returned_tuples=True)
    vm.execute('SlashCmdList={};function GetLocale()return "enUS"end; function CreateFrame()return{RegisterEvent=function()end,SetScript=function()end}end')
    archive=os.environ.get('HU_LOCALIZATION_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:
            prefix=CONFIG['main_toc'].rsplit('/',1)[0]+'/'
            contents=[z.read(prefix+name).decode('utf-8-sig')for name in ['MortoizeLocale.lua','MortoizeMessages.lua']]
    else:contents=[(SOURCE/name).read_text(encoding='utf-8-sig')for name in ['MortoizeLocale.lua','MortoizeMessages.lua']]
    for text in contents:vm.execute(text)
    loc=vm.globals()[CATALOG['addon']+'_DocumentationLocale']
    loc.Selection=vm.eval('function()return "huHU"end')
    return vm,loc

class ReviewedHungarianTests(unittest.TestCase):
    def test_compiler_accepts_reviewed_current_input(self):
        self.assertTrue(localization.compile_files(ROOT))

    def test_actual_reviewed_routes_and_english_fallback(self):
        for model_name,model in MODELS:
            vm,loc=runtime(model)
            for key,expected in POLICY['reviewed_messages'].items():
                with self.subTest(vm=model_name,key=key):
                    self.assertEqual(loc.TextID(loc,key,'huHU'),expected['huHU'])
                    self.assertEqual(loc.TextID(loc,key,'enUS'),expected['enUS'])
                    self.assertEqual(loc.Text(loc,expected['enUS'],'ELAVULT_INLINE_HU','huHU'),expected['huHU'])
                    self.assertEqual(loc.Source(loc,expected['enUS'],'huHU'),expected['huHU'])
            self.assertEqual(vm.eval('GetLocale()'),'enUS')

    def test_native_aliases_data_keys_and_unregistered_user_data_are_unchanged(self):
        for model_name,model in MODELS:
            _,loc=runtime(model)
            for value in [*POLICY.get('excluded_source_literals',{}),'USER Search / Stormwind / Strength 749172','|Hitem:49623:0:0:0:0:0:0:0|h[Shadowmourne]|h']:
                with self.subTest(vm=model_name,value=value):
                    self.assertEqual(loc.Source(loc,value,'huHU'),value)
                    self.assertEqual(loc.Source(loc,value,'enUS'),value)

    def test_identifying_game_labels_have_the_same_result_on_all_routes(self):
        for model_name,model in MODELS:
            _,loc=runtime(model)
            for name in ['Strength','Haste','Spellbook','Officer Note','Guild Note','Item','Engineering','Defense skill']:
                key=loc.englishIndex[name]
                with self.subTest(vm=model_name,name=name):
                    self.assertEqual(loc.Text(loc,name,'HIBAS_MAGYAR_NEV','huHU'),name)
                    self.assertEqual(loc.Source(loc,name,'huHU'),name)
                    if key:self.assertEqual(loc.TextID(loc,key,'huHU'),name)

    def test_stale_cache_content_cannot_compile(self):
        # Exercise the actual compiler boundary with valid-format semantic
        # corruption; no failing infrastructure/import is accepted as evidence.
        key=next(iter(POLICY['reviewed_messages']))
        real_read=Path.read_text
        def compile_mutation(mutated):
            def read(path,*args,**kwargs):
                if path.resolve()==(ROOT/'docs/messages.json').resolve():return json.dumps(mutated,ensure_ascii=False)
                return real_read(path,*args,**kwargs)
            with patch.object(Path,'read_text',read):return localization.compile_files(ROOT)
        for bad in ['A Donyecki Népköztársaság miniszterelnöke.','DKP levonva.','Sietség','Régi cache-ből visszahozott idegen tartalom']:
            mutated=copy.deepcopy(CATALOG);mutated['messages'][key]['huHU']=bad
            with self.subTest(bad=bad),self.assertRaisesRegex(ValueError,'reviewed source/value'):
                compile_mutation(mutated)
        mutated=copy.deepcopy(CATALOG);mutated['messages'][key]['enUS']='description'
        with self.assertRaisesRegex(ValueError,'reviewed source/value'):compile_mutation(mutated)

    def test_unreviewed_new_protected_label_and_foreign_content_are_rejected(self):
        for en,hu in [('Engineering','Gépház'),('Strength','Erő'),('Current group:','A Donyecki Népköztársaság miniszterelnöke.')]:
            mutated=copy.deepcopy(CATALOG);mutated['messages']['NEW_AUTHORING_CONTROL']={'enUS':en,'huHU':hu}
            with self.subTest(en=en),self.assertRaises(ValueError):validate_catalog(mutated,ROOT)

    def test_contextual_hungarian_and_unchanged_native_source_are_valid(self):
        mutated=copy.deepcopy(CATALOG)
        for index,(en,hu)in enumerate([('Main window','Főablak'),('Follow building passages','Kövesd az épület folyosóit.'),('Personal defense','Saját védelem'),('Release spirit','Lélek elengedése')]):
            mutated['messages']['CONTEXT_CONTROL_'+str(index)]={'enUS':en,'huHU':hu}
        validate_catalog(mutated,ROOT)

    def test_old_extraction_cannot_rebind_data_or_native_alias(self):
        for literal in POLICY.get('excluded_source_literals',{}):
            mutated=copy.deepcopy(CATALOG);mutated['sourceIndex'][literal]=next(iter(POLICY['reviewed_messages']))
            with self.subTest(literal=literal),self.assertRaisesRegex(ValueError,'Data/native alias'):
                validate_catalog(mutated,ROOT)

if __name__=='__main__':unittest.main()
