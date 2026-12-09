"""Stable product identity across locale changes and option-tree rebuilds."""
import json,unittest
from pathlib import Path
from test_localization import runtime
ROOT=Path(__file__).resolve().parents[1]
EXPECTED="|cff76b8e7Mortoize's|r |cffd7b56dDeathRoll Mate|r"
class DesignIdentityTests(unittest.TestCase):
    def test_product_identity_survives_language_switch_and_tree_rebuild(self):
        vm=runtime()
        vm.globals().expected=EXPECTED
        vm.execute("""local root={type='group',name='stale',args={sentinel={type='execute',name='Action',func=function()return 'kept'end}}}
        ElvUI[1].Options.args[L.rootKey]=root
        for _,code in ipairs(L.order)do
          L:SetSelection(code);assert(L:InstallOptions())
          assert(root.name==expected and root.args.sentinel.func()=='kept')
        end
        local replacement={type='group',name='rebuilt',args={}}
        ElvUI[1].Options.args[L.rootKey]=replacement
        assert(L:InstallOptions() and replacement.name==expected)
        """)
    def test_main_and_documentation_labels_use_the_same_product_palette(self):
        config=json.loads((ROOT/'release-manifest.json').read_text('utf-8-sig'))
        def title(name):return next(x[10:]for x in (ROOT/config['files'][name]).read_text('utf-8-sig').splitlines()if x.startswith('## Title: '))
        main=title(config['main_toc'])
        self.assertIn(EXPECTED,main)
        docs=next(n for n in config['files'] if n.endswith('_Documentation.toc'))
        self.assertEqual(main+' - Documentation',title(docs))
if __name__=='__main__':unittest.main()
