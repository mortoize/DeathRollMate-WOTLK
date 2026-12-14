"""Installer compiler regressions shared by the independent own products."""
from pathlib import Path
import tempfile
import unittest
from unittest import mock
import publication


class CompilerCompatibilityTests(unittest.TestCase):
    def test_compiler_rejects_empty_validation_set(self):
        import lua_compat
        with self.assertRaisesRegex(ValueError, 'No Lua source'):
            lua_compat.validate_lua({'LICENSE': b'Synthetic license'})

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.source = self.root / 'Source/Fixture'
        self.source.mkdir(parents=True)
        (self.source/'Fixture.toc').write_text('## Interface: 30300\n## Version: 1.0.0-RC1\nmain.lua\n', encoding='utf-8')
        (self.source/'main.lua').write_bytes(b'return 42\n')
        (self.root/'LICENSE').write_text('Synthetic license', encoding='utf-8')
        self.config = {'roots': ['Fixture'], 'main_toc': 'Fixture/Fixture.toc',
            'version': '1.0.0-RC1', 'license_payload': 'Fixture/LICENSE',
            'files': {'Fixture/Fixture.toc': 'Source/Fixture/Fixture.toc',
                      'Fixture/main.lua': 'Source/Fixture/main.lua', 'Fixture/LICENSE': 'LICENSE'}}

    def test_publisher_rejects_luajit_only_failure(self):
        (self.source/'main.lua').write_bytes(b'return "\\["\n')
        with self.assertRaisesRegex(ValueError, 'luajit21'):
            publication.payloads(self.root, self.config)

    def test_publisher_rejects_inline_xml_error(self):
        (self.source/'ui.xml').write_text('<Ui><Frame><Scripts><OnLoad>function(</OnLoad></Scripts></Frame></Ui>', encoding='utf-8')
        self.config['files']['Fixture/ui.xml'] = 'Source/Fixture/ui.xml'
        with self.assertRaisesRegex(ValueError, 'ui.xml.*OnLoad'):
            publication.payloads(self.root, self.config)

    def test_publisher_rejects_lua51_only_failure(self):
        (self.source/'main.lua').write_bytes(b'goto done\n::done::\nreturn 42\n')
        with self.assertRaisesRegex(ValueError, 'lua51'):
            publication.payloads(self.root, self.config)

    def test_publisher_rejects_large_child_constant_pool(self):
        rows = [b'{value="entry%05d"}' % i for i in range(36000)]
        (self.source/'main.lua').write_bytes(b'return function()return {'+b','.join(rows)+b'}end')
        with self.assertRaisesRegex(ValueError, 'constant budget'):
            publication.payloads(self.root, self.config)

    def test_publisher_rejects_large_numeric_constant_pool(self):
        statements = [b'n=n+%d;' % (1000000+i) for i in range(36000)]
        (self.source/'main.lua').write_bytes(b'local n=0;'+b''.join(statements)+b'return n')
        with self.assertRaisesRegex(ValueError, 'constant budget'):
            publication.payloads(self.root, self.config)

    def test_publisher_accepts_binary_strings_on_both_backends(self):
        import lua_compat
        data = b'return "\\000\\255\\034\\092"\n'
        (self.source/'main.lua').write_bytes(data)
        files = publication.payloads(self.root, self.config)
        result = lua_compat.validate_lua(files)
        self.assertEqual({'lua51', 'luajit21'}, set(result))
        for backend in result:
            vm = lua_compat.import_module('lupa.'+backend).LuaRuntime(encoding=None)
            self.assertEqual(b'\x00\xff"\\', vm.execute(files['Fixture/main.lua']))

    def test_publisher_requires_both_backends(self):
        import lua_compat
        original = lua_compat.import_module
        def missing(name):
            if name == 'lupa.luajit21':
                raise ImportError('synthetic unavailable backend')
            return original(name)
        with mock.patch.object(lua_compat, 'import_module', side_effect=missing):
            with self.assertRaisesRegex(ValueError, 'luajit21.*required'):
                publication.payloads(self.root, self.config)

    def test_constant_budget_accepts_exact_pool_and_rejects_next(self):
        import lua_compat
        cases = [('gc', b'return {{name="a"},{name="b"},{name="c"}}'),
                 ('numeric', b'local n=0;n=n+1000000;n=n+1000001;n=n+1000002;return n')]
        for field, data in cases:
            with self.subTest(pool=field):
                files = {'boundary.lua': data}
                pool = lua_compat.validate_lua(files)['luajit21'][field]
                self.assertGreater(pool, 1)
                self.assertEqual(pool, lua_compat.validate_lua(files, constant_limit=pool)['luajit21'][field])
                self.assertEqual(pool, lua_compat.validate_lua(files, constant_limit=pool+1)['luajit21'][field])
                with self.assertRaisesRegex(ValueError, 'constant budget'):
                    lua_compat.validate_lua(files, constant_limit=pool-1)


if __name__ == '__main__':
    unittest.main()
