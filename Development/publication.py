"""Portable, explicit-manifest WotLK package validation and deterministic builds."""
from pathlib import Path,PurePosixPath
import argparse,hashlib,json,os,posixpath,re,subprocess,sys,zipfile
import xml.etree.ElementTree as ET
from io import BytesIO

REPO=Path(__file__).resolve().parents[1]
FORBIDDEN={'source','development','developer','planning','wtf','savedvariables','__pycache__','.git'}

def load_config(repo=REPO):return json.loads((repo/'release-manifest.json').read_text('utf-8'))
def safe_name(name):
    if not isinstance(name,str)or'\\'in name or':'in name or any(ord(c)<32 for c in name):raise ValueError('Unsafe archive path')
    parts=PurePosixPath(name).parts
    if not parts or name.startswith('/')or any(p in ['.','..','']for p in name.split('/')):raise ValueError('Unsafe archive path')
    return parts

def payloads(repo=REPO,config=None,parse_lua=True):
    config=config or load_config(repo);files={};folded=set();roots=set(config['roots'])
    for name,origin in config['files'].items():
        parts=safe_name(name)
        if parts[0]not in roots or any(p.lower()in FORBIDDEN for p in parts):raise ValueError('Non-runtime path: '+name)
        if name.casefold()in folded:raise ValueError('Case-colliding payload: '+name)
        folded.add(name.casefold());safe_name(origin)
        path=repo/origin
        if not path.resolve().is_relative_to(repo.resolve()):raise ValueError('Source escapes repository: '+origin)
        files[name]=path.read_bytes()
    if {n.split('/')[0]for n in files}!=roots:raise ValueError('Addon roots do not match manifest')
    for root in roots:
        if root+'/'+root+'.toc'not in files:raise ValueError('Missing addon TOC: '+root)
    main=config['main_toc'];toc=files[main].decode('utf-8-sig')
    field=config.get('version_field','Version')
    m=re.search(r'^##\s*'+re.escape(field)+r':\s*([^\r\n]+)',toc,re.M)
    if not m or m[1].strip()!=config['version']:raise ValueError('Release and primary TOC versions differ')
    # Only root TOCs and their transitive XML includes are client load entries.
    # Embedded libraries may ship standalone TOCs for optional development deps.
    spelling={n.casefold():n for n in files};pending=[r+'/'+r+'.toc'for r in roots];visited=set()
    while pending:
        name=pending.pop()
        if name in visited:continue
        visited.add(name);data=files[name];refs=[]
        if name.endswith('.toc'):
            text=data.decode('utf-8-sig')
            if not re.search(r'^##\s*Interface:\s*30300\s*$',text,re.M):raise ValueError('Not original WotLK TOC: '+name)
            refs=[x.strip()for x in text.splitlines()if x.strip()and not x.lstrip().startswith('#')]
        elif name.endswith('.xml'):
            refs=[x.get('file')for x in ET.fromstring(data).iter()if x.tag.rsplit('}',1)[-1]in ['Script','Include']and x.get('file')]
        for ref in refs:
            dest=posixpath.normpath(posixpath.dirname(name)+'/'+ref.replace('\\','/'))
            if dest.casefold()not in spelling:raise ValueError('Missing TOC/XML reference: '+name+' -> '+dest)
            actual=spelling[dest.casefold()]
            if actual.endswith(('.xml','.toc')):pending.append(actual)
    if config['license_payload']not in files or not files[config['license_payload']].strip():raise ValueError('Missing release license')
    if parse_lua:
        from lupa.lua51 import LuaRuntime
        vm=LuaRuntime(encoding=None);parse=vm.eval('function(s,n)local f,e=loadstring(s,n);return f~=nil,e end')
        for name,data in files.items():
            if name.endswith('.lua'):
                ok,error=parse(data.removeprefix(b'\xef\xbb\xbf'),name.encode())
                if not ok:raise ValueError((name,error))
    return files

def archive_bytes(files):
    stream=BytesIO()
    with zipfile.ZipFile(stream,'w')as z:
        for name,data in sorted(files.items()):
            info=zipfile.ZipInfo(name,(2026,1,1,0,0,0));info.external_attr=0o644<<16
            z.writestr(info,data,compress_type=zipfile.ZIP_DEFLATED,compresslevel=9)
    return stream.getvalue()

def immutable_write(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    if path.exists():
        if path.read_bytes()!=data:raise ValueError('Immutable release already differs: '+str(path))
    else:
        with path.open('xb')as f:f.write(data)

def git(repo,*args):
    p=subprocess.run(['git','-C',str(repo),*args],capture_output=True,text=True,encoding='utf-8')
    return p.stdout.strip()if p.returncode==0 else None

def build(repo=REPO,out=None):
    config=load_config(repo);files=payloads(repo,config);data=archive_bytes(files)
    out=out or repo/'dist';name=config['asset_name'].format(version=config['version']);path=out/name
    immutable_write(path,data)
    with zipfile.ZipFile(path)as z:
        if z.testzip()or{n:z.read(n)for n in z.namelist()}!=files:raise ValueError('Built ZIP verification failed')
    checksum=hashlib.sha256(data).hexdigest()
    evidence={'addon':config['addon'],'version':config['version'],'repository':config['repository'],
      'source_commit':git(repo,'rev-parse','HEAD'),'source_dirty':bool(git(repo,'status','--porcelain')),'python':sys.version.split()[0],
      'asset':name,'sha256':checksum,'files':{n:hashlib.sha256(v).hexdigest()for n,v in sorted(files.items())},
      'roots':config['roots'],'native_client_tested':False}
    # Metadata describes this build; the installer ZIP itself is immutable.
    (out/'SHA256SUMS.txt').write_text(checksum+'  '+name+'\n','utf-8',newline='\n')
    (out/'build-manifest.json').write_text(json.dumps(evidence,indent=2)+'\n','utf-8',newline='\n')
    notes='# '+config['addon']+' '+config['version']+'\n\n'+config.get('release_notes','Versioned WotLK package.')+'\n\nOriginal WoW 3.3.5a, build 12340, Interface 30300, Lua 5.1.\n\nInstall these folders directly into Interface/AddOns:\n'+''.join('- `'+r+'`\n'for r in config['roots'])+'\nKeep existing WTF/SavedVariables. Offline checks and native client acceptance are separate; no new native acceptance is claimed by this package build.\n\nSource commit: `'+str(evidence['source_commit'])+'`. SHA256SUMS.txt and build-manifest.json accompany the installer.\n'
    (out/'release-notes.md').write_text(notes,'utf-8',newline='\n')
    return evidence

def validate_publication(repo=REPO):
    m=json.loads((repo/'publication-manifest.json').read_text('utf-8'));paths=m['files'];seen=set()
    for name in paths:
        safe_name(name)
        if name.casefold()in seen:raise ValueError('Case-colliding Git path')
        seen.add(name.casefold())
        p=repo/name
        if not p.is_file()or not p.resolve().is_relative_to(repo.resolve()):raise ValueError('Invalid Git source '+name)
        if any(x.lower()in ['wtf','savedvariables','.preview-profile','.browser-profile','__pycache__','bin','obj']for x in PurePosixPath(name).parts):raise ValueError('Private/generated Git input '+name)
    tracked=git(repo,'ls-files','-z')
    if tracked:
        actual={x for x in tracked.split('\0')if x}
        if actual!=set(paths):raise ValueError('Git index differs from publication manifest: '+str(sorted(actual.symmetric_difference(paths))[:12]))
    return len(paths)

def ci(repo=REPO):
    validate_publication(repo);config=load_config(repo)
    from release_integration import attach_evidence
    from regression import run
    run(repo,config)
    result=build(repo);attach_evidence(result,repo/'dist');print(json.dumps({'version':result['version'],'files':len(result['files']),'sha256':result['sha256']},indent=2))

def dependencies(repo=REPO):
    config=load_config(repo)
    for item in config.get('ci_dependencies',[]):
        if not re.fullmatch(r'(?:mortoize|ElvUI-WotLK)/[A-Za-z0-9_-]+',item['repository']):raise ValueError('Unexpected CI dependency owner')
        if not re.fullmatch(r'[0-9a-f]{40}',item['commit']):raise ValueError('Dependency must be pinned to commit')
        dest=repo.parent/item['directory'];safe_name(item['directory'])
        if dest.exists():
            if git(dest,'rev-parse','HEAD')!=item['commit']:raise ValueError('Existing dependency differs: '+str(dest))
            continue
        subprocess.run(['git','clone','--quiet','--filter=blob:none','--no-checkout','https://github.com/'+item['repository']+'.git',str(dest)],check=True)
        subprocess.run(['git','-C',str(dest),'checkout','--quiet','--detach',item['commit']],check=True)

def main():
    p=argparse.ArgumentParser();p.add_argument('action',choices=['ci','build','validate','dependencies','version']);p.add_argument('--out',type=Path);args=p.parse_args()
    if args.action=='ci':ci()
    elif args.action=='build':print(json.dumps(build(out=args.out),indent=2))
    elif args.action=='validate':validate_publication();print('Validated',len(payloads()),'runtime files')
    elif args.action=='dependencies':dependencies()
    else:print(load_config()['version'])
if __name__=='__main__':main()
