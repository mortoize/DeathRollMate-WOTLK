"""Behavioral release guards with synthetic sources and a local fake release service."""
from pathlib import Path
import hashlib,json,tempfile,unittest,zipfile
import publication as package
from publish_release import publish
from test_release_integration_gate import certify_fixture

class PackageTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.root=Path(self.tmp.name)
        d=self.root/'Source/Fixture';d.mkdir(parents=True)
        (d/'Fixture.toc').write_text('## Interface: 30300\n## Version: 1.0.0-RC1\nmain.lua\n','utf-8')
        (d/'main.lua').write_bytes(b'return 42\n');(self.root/'LICENSE').write_text('Synthetic license fixture\n','utf-8')
        self.config={'addon':'Fixture','repository':'mortoize/Fixture','version':'1.0.0-RC1','main_toc':'Fixture/Fixture.toc','roots':['Fixture'],'license_payload':'Fixture/LICENSE','asset_name':'Fixture-{version}.zip','files':{'Fixture/Fixture.toc':'Source/Fixture/Fixture.toc','Fixture/main.lua':'Source/Fixture/main.lua','Fixture/LICENSE':'LICENSE'}}
    def save(self):(self.root/'release-manifest.json').write_text(json.dumps(self.config),'utf-8')
    def test_explicit_payload_and_deterministic_zip_exclude_unlisted_private_files(self):
        (self.root/'Source/Fixture/SavedVariables.lua').write_text('private','utf-8');self.save()
        a=package.build(self.root);b=package.build(self.root)
        self.assertEqual(a['sha256'],b['sha256'])
        with zipfile.ZipFile(self.root/'dist'/a['asset'])as z:self.assertEqual(set(self.config['files']),set(z.namelist()));self.assertEqual(b'return 42\n',z.read('Fixture/main.lua'))
    def test_unsafe_case_colliding_and_non_runtime_paths_are_rejected(self):
        cases=['../escape.lua','Fixture/../escape.lua','C:/escape.lua','Fixture/Development/a.lua','Fixture/bad\x00.lua','Fixture\\bad.lua']
        for index,name in enumerate(cases):
            with self.subTest(case=index):
                c={**self.config,'files':{**self.config['files'],name:'Source/Fixture/main.lua'}}
                with self.assertRaises(ValueError):package.payloads(self.root,c)
        c={**self.config,'files':{**self.config['files'],'Fixture/MAIN.lua':'Source/Fixture/main.lua'}}
        with self.assertRaisesRegex(ValueError,'Case-colliding'):package.payloads(self.root,c)
    def test_invalid_lua_and_missing_xml_reference_create_no_partial_archive(self):
        self.save();(self.root/'Source/Fixture/main.lua').write_text('function(','utf-8')
        with self.assertRaises(ValueError):package.build(self.root)
        self.assertFalse((self.root/'dist').exists())
        (self.root/'Source/Fixture/main.lua').write_text('return 42','utf-8')
        (self.root/'Source/Fixture/ui.xml').write_text('<Ui><Script file="missing.lua"/></Ui>','utf-8')
        self.config['files']['Fixture/ui.xml']='Source/Fixture/ui.xml';self.save();(self.root/'Source/Fixture/Fixture.toc').write_bytes(b'## Interface: 30300\n## Version: 1.0.0-RC1\nmain.lua\nui.xml\n')
        with self.assertRaisesRegex(ValueError,'Missing TOC/XML reference'):package.build(self.root)
        self.assertFalse((self.root/'dist').exists())
    def test_version_license_and_wotlk_interface_are_required(self):
        for field,value in [('version','9.0.0'),('license_payload','Fixture/absent-license')]:
            with self.subTest(field=field):
                with self.assertRaises(ValueError):package.payloads(self.root,{**self.config,field:value})
        (self.root/'Source/Fixture/Fixture.toc').write_text('## Interface: 30403\n## Version: 1.0.0-RC1\nmain.lua\n','utf-8')
        with self.assertRaisesRegex(ValueError,'Not original WotLK'):package.payloads(self.root,self.config)
    def test_existing_installer_is_immutable(self):
        self.save();a=package.build(self.root);path=self.root/'dist'/a['asset'];old=path.read_bytes()
        (self.root/'Source/Fixture/main.lua').write_text('return 43','utf-8')
        with self.assertRaisesRegex(ValueError,'Immutable release'):package.build(self.root)
        self.assertEqual(old,path.read_bytes())
    def test_missing_source_and_parent_escape_fail_before_writing(self):
        for origin in ['Source/Fixture/missing.lua','../outside.lua']:
            c={**self.config,'files':{**self.config['files'],'Fixture/main.lua':origin}}
            with self.subTest(origin=origin):
                with self.assertRaises((ValueError,FileNotFoundError)):package.payloads(self.root,c)
        self.assertFalse((self.root/'dist').exists())
    def test_legacy_source_bytes_and_line_endings_are_preserved(self):
        raw=b"return '\xff'\r\n";(self.root/'Source/Fixture/main.lua').write_bytes(raw);self.save()
        result=package.build(self.root)
        with zipfile.ZipFile(self.root/'dist'/result['asset'])as z:self.assertEqual(raw,z.read('Fixture/main.lua'))

    def test_case_insensitive_legacy_references_preserve_archive_spelling(self):
        (self.root/'Source/Fixture/Fixture.toc').write_bytes(b'## Interface: 30300\n## Version: 1.0.0-RC1\nMAIN.lua\n')
        self.save();result=package.build(self.root)
        with zipfile.ZipFile(self.root/'dist'/result['asset'])as z:
            self.assertIn('Fixture/main.lua',z.namelist());self.assertNotIn('Fixture/MAIN.lua',z.namelist())

    def test_unused_embedded_library_toc_is_not_a_client_entry(self):
        (self.root/'Source/Fixture/library.toc').write_bytes(b'## Interface: 11200\noptional-missing.lua\n')
        self.config['files']['Fixture/library.toc']='Source/Fixture/library.toc';self.save()
        result=package.build(self.root)
        with zipfile.ZipFile(self.root/'dist'/result['asset'])as z:self.assertEqual(b'return 42\n',z.read('Fixture/main.lua'))

class FakeRelease:
    def __init__(self,draft=True):self.exists=False;self.draft=draft;self.assets={};self.uploads=[];self.published=[];self.prerelease=True
    def view(self,tag):return {'isDraft':self.draft,'isPrerelease':self.prerelease,'assets':[{'name':n}for n in self.assets],'url':'https://example.invalid/release'}if self.exists else None
    def create(self,tag,notes):self.exists=True;self.draft=True
    def upload(self,tag,path):self.assets[path.name]=path.read_bytes();self.uploads.append(path.name)
    def download(self,tag,name):return self.assets[name]
    def publish(self,tag,prerelease):self.draft=False;self.published.append(prerelease);self.prerelease=prerelease

class PublishTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.dist=Path(self.tmp.name)
        payload=b'verified installer';(self.dist/'Fixture.zip').write_bytes(payload)
        (self.dist/'SHA256SUMS.txt').write_text(hashlib.sha256(payload).hexdigest()+'  Fixture.zip\n','utf-8')
        (self.dist/'build-manifest.json').write_text(json.dumps({'version':'1.0.0-RC1','repository':'mortoize/Fixture','asset':'Fixture.zip','sha256':hashlib.sha256(payload).hexdigest()}),'utf-8')
        certify_fixture(self.dist)
    def test_rc_upload_is_verified_then_published_as_prerelease(self):
        f=FakeRelease();publish('v1.0.0-RC1',self.dist,f)
        self.assertFalse(f.draft);self.assertEqual([True],f.published);self.assertEqual({name:(self.dist/name).read_bytes() for name in ['Fixture.zip','SHA256SUMS.txt','build-manifest.json','integration-results.json']},f.assets)
    def test_partial_draft_resumes_without_reuploading_existing_assets(self):
        f=FakeRelease();f.exists=True;f.assets['Fixture.zip']=(self.dist/'Fixture.zip').read_bytes()
        publish('v1.0.0-RC1',self.dist,f)
        self.assertEqual(['SHA256SUMS.txt','build-manifest.json','integration-results.json'],f.uploads);self.assertFalse(f.draft)
    def test_existing_published_release_is_verified_without_mutation(self):
        f=FakeRelease();publish('v1.0.0-RC1',self.dist,f);f.uploads=[];f.published=[]
        publish('v1.0.0-RC1',self.dist,f);self.assertEqual([],f.uploads);self.assertEqual([],f.published)
    def test_conflicting_remote_asset_prevents_publication(self):
        f=FakeRelease();f.exists=True;f.assets['Fixture.zip']=b'other content'
        with self.assertRaisesRegex(ValueError,'Existing release asset differs'):publish('v1.0.0-RC1',self.dist,f)
        self.assertTrue(f.draft);self.assertEqual([],f.uploads);self.assertEqual([],f.published)
    def test_tag_or_local_checksum_mismatch_never_creates_a_release(self):
        f=FakeRelease()
        with self.assertRaises(ValueError):publish('v9.0.0',self.dist,f)
        (self.dist/'Fixture.zip').write_bytes(b'tampered')
        with self.assertRaisesRegex(ValueError,'checksum'):publish('v1.0.0-RC1',self.dist,f)
        self.assertFalse(f.exists)
    def test_stable_release_uses_the_stable_channel(self):
        p=self.dist/'build-manifest.json';m=json.loads(p.read_text('utf-8'));m['version']='1.0.0';p.write_text(json.dumps(m),'utf-8')
        f=FakeRelease();result=publish('v1.0.0',self.dist,f)
        self.assertEqual([False],f.published);self.assertFalse(result['isPrerelease'])
    def test_invalid_checksum_file_prevents_creating_a_release(self):
        (self.dist/'SHA256SUMS.txt').write_text('wrong checksums','utf-8');f=FakeRelease()
        with self.assertRaisesRegex(ValueError,'Checksum manifest'):publish('v1.0.0-RC1',self.dist,f)
        self.assertFalse(f.exists)
    def test_artifact_from_another_commit_never_creates_a_release(self):
        f=FakeRelease()
        with self.assertRaisesRegex(ValueError,'source commit'):publish('v1.0.0-RC1',self.dist,f,expected_commit='a'*40)
        self.assertFalse(f.exists)

    def test_published_missing_asset_or_wrong_channel_is_rejected_without_mutation(self):
        for missing in (True,False):
            with self.subTest(missing=missing):
                f=FakeRelease();publish('v1.0.0-RC1',self.dist,f);f.uploads=[];f.published=[]
                if missing:del f.assets['SHA256SUMS.txt']
                else:f.prerelease=False
                with self.assertRaises(ValueError):publish('v1.0.0-RC1',self.dist,f)
                self.assertEqual([],f.uploads);self.assertEqual([],f.published)
    def test_corrupted_upload_remains_draft_and_never_publishes(self):
        class CorruptUpload(FakeRelease):
            def upload(self,tag,path):super().upload(tag,path);self.assets[path.name]=b'corrupt'
        f=CorruptUpload()
        with self.assertRaisesRegex(ValueError,'Uploaded release asset differs'):publish('v1.0.0-RC1',self.dist,f)
        self.assertTrue(f.draft);self.assertEqual([],f.published)

if __name__=='__main__':unittest.main()
