from runtime import native,ROOT
from pathlib import Path
import hashlib

LIB=Path(r'E:\world of warcraft 3.3.5a hd\Interface\AddOns\ElvUI_OptionsUI\Libraries\Ace3')
def run():
    vm,m=native()
    fixture=ROOT.parent/'Mortoizes_Auctions/Development/tests/help_dialog_fixture.lua'
    vm.execute(fixture.read_text('utf8').split('\n',1)[1])
    vm.execute('function HELP_GUI:RegisterWidgetType()end')
    for lib in ('AceConfigRegistry','AceConfigDialog'):
        vm.execute((LIB/f'AceConfig-3.0/{lib}-3.0/{lib}-3.0.lua').read_text('utf-8-sig'),name='@ElvUI/'+lib)
    checks=vm.execute(r'''
local M=ElvUI[1].DeathRollMate;local E=ElvUI[1];local n=0
local function check(v,label)assert(v,label);n=n+1 end
E.Libs={AceConfigRegistry=HELP_REGISTRY,AceConfigDialog=HELP_DIALOG}
E.Options={type='group',name='ElvUI',args={}};M:InsertOptions();HELP_REGISTRY:RegisterOptionsTable('ElvUI',E.Options)
local frame=HELP_GUI:Create('Frame');HELP_DIALOG.OpenFrames.ElvUI=frame
local root=E.Options.args.deathRollMate;local locale=M.DocumentationLocale
local function read(page,chapter)
 HELP_LABELS={};HELP_WIDGETS={};local g=HELP_GUI:Create('SimpleGroup')
 local path={'deathRollMate',page};if chapter then path[3]=chapter end
 HELP_DIALOG:FeedGroup('ElvUI',E.Options,g,frame,path)
 local text={};for _,l in ipairs(HELP_LABELS)do if l.kind=='Label'and type(l.text)=='string'then text[#text+1]=l.text end end
 for _,w in ipairs(HELP_WIDGETS)do check(w.type~='TabGroup'and w.type~='TreeGroup','one external tree with no second navigation')end
 return table.concat(text,'\n')
end
local pages=0;for _,v in pairs(root.args)do if v.type=='group'and not v.inline then pages=pages+1 end end
check(pages==7,'seven external pages')
for _,language in ipairs({'huHU','enUS'})do
 M:Settings().language=language;MortoizeLocale_DeathRollMate=language
 for _,page in ipairs({'overview','rules','bets','communication','appearance','diagnostics','help'})do check(#read(page)>30,'native page has content: '..page)end
 check(#read('help')>300,'Help parent has complete quick start')
 for _,id in ipairs(locale.guide.order)do check(#read('help',id)>200,'native Help chapter has content: '..id)end
end
locale.query='nincsilyenegyetlenfejezet';check(read('help'):find('No matching chapters. Clear the search to read the guide.',1,true),'empty search is readable')
M:Settings().language='huHU';MortoizeLocale_DeathRollMate='huHU';locale.query='elszámolás';check(#read('help')>200,'Hungarian accented search finds text')
locale.query='';M:NewGame();check(root.args.rules.args.limits.args.start.disabled(),'rule editing disabled in active native page')
local controls=0
local function walk(node,help)
 if node.type=='input'or node.type=='range'then check(node.dialogControl==(node.type=='input'and(help and locale:InputControl()or 'DeathRollMateInput')or 'DeathRollMateSlider'),'dedicated focus control');controls=controls+1 end
 if node.args then for key,v in pairs(node.args)do walk(v,help or key=='help')end end
end
walk(root);check(controls>=14,'numeric/search/range editors are covered')
local before=frame;M:OpenOptions('help');check(HELP_DIALOG.OpenFrames.ElvUI==before,'open Help retains already open EC frame')
return n
''',name='@DeathRollMate/options-tests')
    print({'native_options_checks':checks})
    return checks

if __name__=='__main__':run()
