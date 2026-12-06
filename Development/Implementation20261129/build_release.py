"""Package the tested working source. Does not deploy or modify the live client."""
from pathlib import Path
import hashlib,json,re,zipfile

HERE=Path(__file__).resolve().parent;ROOT=HERE.parents[1];SOURCE=ROOT/'Source/DeathRollMate'
sha=lambda data:hashlib.sha256(data).hexdigest()
def build(evidence_dir=HERE):
    toc=(SOURCE/'DeathRollMate.toc').read_text('utf8');version=re.search(r'^## Version: (.+)$',toc,re.M)[1]
    report=json.loads((SOURCE/'TEST_RESULTS.json').read_text('utf8'))
    assert report['version']==version and report['passed']>0 and all(c['passed'] for c in report['checks'])
    assert all(sha((SOURCE/n).read_bytes())==h for n,h in report['lua_sha256'].items()),'Source changed since full native test'
    assert 'M.version = "'+version+'"' in (SOURCE/'DeathRollMate.lua').read_text('utf8')
    target=ROOT/'Package'/('Mortoizes_DeathrollMate_v'+version+'.zip')
    files=sorted(p for p in SOURCE.rglob('*') if p.is_file())
    assert len(files)==20 and not any(p.suffix.lower() in {'.py','.pyc','.zip'} for p in files)
    before={str(p.relative_to(SOURCE)).replace('\\','/'):sha(p.read_bytes()) for p in files}
    with zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as archive:
        for p in files:
            name='DeathRollMate/'+p.relative_to(SOURCE).as_posix()
            entry=zipfile.ZipInfo(name,(2026,11,29,0,0,0));entry.compress_type=zipfile.ZIP_DEFLATED;entry.external_attr=0o100644<<16
            archive.writestr(entry,p.read_bytes())
    with zipfile.ZipFile(target) as archive:
        assert archive.testzip() is None
        assert {n.removeprefix('DeathRollMate/'):sha(archive.read(n)) for n in archive.namelist()}==before
    client=Path(r'E:\world of warcraft 3.3.5a hd\Interface\AddOns')
    native=[client/'ElvUI/Core'/n for n in ('Math.lua','Movers.lua','Config.lua','Toolkit.lua')]
    native+=[client/'ElvUI/Modules/Skins/Skins.lua',client/'ElvUI/Modules/Skins/Addons/Ace3.lua']
    ace=client/'ElvUI_OptionsUI/Libraries/Ace3'
    native+=[ace/'AceGUI-3.0/AceGUI-3.0.lua']+[ace/'AceGUI-3.0/widgets'/n for n in ('AceGUIWidget-EditBox.lua','AceGUIWidget-Slider.lua','AceGUIWidget-Label.lua','AceGUIContainer-InlineGroup.lua')]
    native+=[ace/f'AceConfig-3.0/{n}-3.0/{n}-3.0.lua' for n in ('AceConfigRegistry','AceConfigDialog')]
    native+=[ROOT.parent/'ElvUI_CarboniteRevisited/Development/reference-social-335/UIPanelTemplates.lua']
    proof={'version':version,'package':str(target),'package_sha256':sha(target.read_bytes()),'package_files':len(files),'package_matches_working_source':True,
        'passed':report['passed'],'lua_files':len(report['lua_sha256']),'source_sha256':before,'native_reference_sha256':{str(p):sha(p.read_bytes()) for p in native},
        'live_client_tested':False,'deployed':False,'live_files_unchanged_during_validation':all(report['live_files_unchanged'].values()),'baseline_archive_sha256':sha((ROOT/'Package/Mortoizes_DeathrollMate_v2.0.0-beta1.zip').read_bytes())}
    (evidence_dir/'RELEASE_PROOF.json').write_text(json.dumps(proof,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
    print(json.dumps({k:proof[k] for k in ('version','package','package_files','package_sha256','passed')},indent=2))
    return proof

if __name__=='__main__':build()
