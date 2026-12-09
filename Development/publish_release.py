"""Publish verified artifacts through a resumable draft, never overwriting assets."""
from pathlib import Path
import argparse,hashlib,json,re,subprocess,tempfile

def command(args):
    p=subprocess.run(args,capture_output=True,text=True,encoding='utf-8')
    if p.returncode:raise RuntimeError(p.stderr.strip())
    return p.stdout

class GitHub:
    def __init__(self,repo):self.repo=repo
    def view(self,tag):
        p=subprocess.run(['gh','release','view',tag,'--repo',self.repo,'--json','isDraft,isPrerelease,assets,url'],capture_output=True,text=True,encoding='utf-8')
        if p.returncode:
            if 'release not found'in p.stderr.lower()or'404'in p.stderr:return None
            raise RuntimeError(p.stderr)
        return json.loads(p.stdout)
    def create(self,tag,notes):
        with tempfile.TemporaryDirectory(prefix='wotlk-release-notes-')as tmp:
            body=Path(tmp)/'notes.md';body.write_text(notes,'utf-8')
            command(['gh','release','create',tag,'--repo',self.repo,'--verify-tag','--draft','--title',tag,'--notes-file',str(body)])
    def download(self,tag,name):
        with tempfile.TemporaryDirectory(prefix='wotlk-release-verify-')as tmp:
            command(['gh','release','download',tag,'--repo',self.repo,'--pattern',name,'--dir',tmp])
            return(Path(tmp)/name).read_bytes()
    def upload(self,tag,path):command(['gh','release','upload',tag,str(path),'--repo',self.repo])
    def publish(self,tag,prerelease):
        args=['gh','release','edit',tag,'--repo',self.repo,'--draft=false','--latest=false'if prerelease else'--latest']
        if prerelease:args.append('--prerelease')
        command(args)

def publish(tag,dist,client=None,repo=None,expected_commit=None):
    m=json.loads((dist/'build-manifest.json').read_text('utf-8'))
    if tag!='v'+m['version']or not re.fullmatch(r'v[0-9A-Za-z._-]+',tag):raise ValueError('Tag does not match built version')
    if expected_commit is not None and m.get('source_commit')!=expected_commit:raise ValueError('Built source commit differs from release checkout')
    from release_integration import require_evidence
    require_evidence(m,dist)
    name=m['asset']
    if not re.fullmatch(r'[A-Za-z0-9._-]+\.zip',name):raise ValueError('Invalid installer asset name')
    installer=dist/name
    if hashlib.sha256(installer.read_bytes()).hexdigest()!=m['sha256']:raise ValueError('Installer checksum differs')
    if(dist/'SHA256SUMS.txt').read_text('utf-8')!=m['sha256']+'  '+name+'\n':raise ValueError('Checksum manifest differs')
    assets=[installer,dist/'SHA256SUMS.txt',dist/'build-manifest.json',dist/'integration-results.json']
    expected={p.name:p.read_bytes()for p in assets}
    client=client or GitHub(repo or m['repository']);current=client.view(tag)
    prerelease=bool(re.search(r'(?:rc|beta|alpha|preview)',m['version'],re.I))
    if current:
        existing={a['name']for a in current['assets']}
        for name in set(expected)&existing:
            if client.download(tag,name)!=expected[name]:raise ValueError('Existing release asset differs: '+name)
        if not current['isDraft']:
            if not set(expected)<=existing:raise ValueError('Published release is incomplete; immutable repair requires review')
            if current.get('isPrerelease')!=prerelease:raise ValueError('Published release channel differs')
            return current
    else:
        notes=(dist/'release-notes.md').read_text('utf-8')if(dist/'release-notes.md').exists()else'Versioned original WotLK 3.3.5a package.'
        client.create(tag,notes);existing=set()
    for path in assets:
        if path.name not in existing:client.upload(tag,path)
    for name,payload in expected.items():
        if client.download(tag,name)!=payload:raise ValueError('Uploaded release asset differs: '+name)
    client.publish(tag,prerelease);return client.view(tag)

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('tag');p.add_argument('--dist',type=Path,default=Path('dist'));p.add_argument('--repo');a=p.parse_args()
    commit=command(['git','-C',str(Path(__file__).resolve().parents[1]),'rev-parse','HEAD']).strip()
    print(json.dumps(publish(a.tag,a.dist,repo=a.repo,expected_commit=commit),indent=2))
