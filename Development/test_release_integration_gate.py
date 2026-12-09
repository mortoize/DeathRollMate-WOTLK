"""Failure propagation and artifact binding for the mandatory integration gate."""
from io import BytesIO
from pathlib import Path
import hashlib
import json
import subprocess
import tempfile
import unittest
import zipfile
from unittest import mock
import publication
import release_integration as gate
from publish_release import publish


def valid_receipt(checksum, subject='ElvUI_GRM'):
    products = json.loads((gate.HERE / 'integration-lock.json').read_text('utf-8'))['products']
    identities = {name: {'sha256': item['sha256'], 'kind': 'locked_release'} for name, item in products.items() if name in gate.contracts.input_products(subject)}
    identities[subject] = {'sha256': checksum, 'kind': 'candidate'}
    return {'schema': 1, 'status': 'passed', 'candidate_sha256': checksum,
            'subject': subject, 'selection': 'candidate_contracts',
            'architecture_sha256': gate.architecture_sha(),
            'inputs': identities,
            'external': {name: value['sha256'] for name, value in json.loads((gate.HERE / 'integration-lock.json').read_text('utf-8'))['external'].items() if name in gate.contracts.external_names(subject)},
            'tests': {name: 'passed' for name in gate.contracts.contract_names(subject)},
            'tests_run': len(gate.contracts.contract_names(subject)), 'failures': 0, 'errors': 0, 'skipped': 0,
            'runner_output': 'Synthetic packaging fixture; no product validation is claimed.'}


def certify_fixture(dist):
    manifest = json.loads((dist / 'build-manifest.json').read_text('utf-8'))
    (dist / 'integration-results.json').write_text(json.dumps(valid_receipt(manifest['sha256'])), 'utf-8')
    gate.attach_evidence(manifest, dist)


class ReleaseIntegrationGateTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)

    def patched_input(self, data=b'begin\nold\nend\n', expected=b'begin\nnew\nend\n'):
        patch = self.root / 'patch.json'
        patch.write_text(json.dumps({'schema': 1, 'replacements': [{'old': 'old', 'new': 'new'}]}), 'utf-8')
        self.cache = self.root / 'cache'
        self.cache.mkdir()
        (self.cache / gate.sha(data)).write_bytes(data)
        item = {'sha256': gate.sha(expected), 'base': {'sha256': gate.sha(data), 'url': 'https://example.invalid/base.lua'},
                'patch': {'file': 'patch.json', 'sha256': gate.sha(patch.read_bytes())}}
        return item, patch, expected

    def test_reviewed_patch_reconstructs_locked_bytes_offline(self):
        item, _, expected = self.patched_input()
        with mock.patch.object(gate, 'HERE', self.root), mock.patch.object(gate.urllib.request, 'urlopen') as network:
            self.assertEqual(expected, gate.fetch_input(item, self.cache, True))
            self.assertEqual(expected, (self.cache / item['sha256']).read_bytes())
            self.assertEqual(expected, gate.fetch_input(item, self.cache, True))
            network.assert_not_called()

    def test_cached_result_cannot_bypass_missing_or_tampered_patch(self):
        item, patch, expected = self.patched_input()
        (self.cache / item['sha256']).write_bytes(expected)
        with mock.patch.object(gate, 'HERE', self.root), mock.patch.object(gate.urllib.request, 'urlopen') as network:
            patch.write_text('tampered', 'utf-8')
            with self.assertRaisesRegex(ValueError, 'checksum differs'):
                gate.fetch_input(item, self.cache, True)
            patch.unlink()
            with self.assertRaises(FileNotFoundError):
                gate.fetch_input(item, self.cache, True)
            network.assert_not_called()
        self.assertEqual(expected, (self.cache / item['sha256']).read_bytes())

    def test_reviewed_patch_rejects_missing_or_ambiguous_context(self):
        item, _, _ = self.patched_input()
        with mock.patch.object(gate, 'HERE', self.root):
            for label, data in [('missing', b'begin\nend\n'), ('ambiguous', b'old\nold\n')]:
                with self.subTest(case=label):
                    item['base']['sha256'] = gate.sha(data)
                    (self.cache / item['base']['sha256']).write_bytes(data)
                    with self.assertRaisesRegex(ValueError, 'match exactly once'):
                        gate.fetch_input(item, self.cache, True)

    def test_reviewed_patch_rejects_wrong_result_without_caching_it(self):
        item, _, _ = self.patched_input()
        item['sha256'] = 'f' * 64
        with mock.patch.object(gate, 'HERE', self.root):
            with self.assertRaisesRegex(ValueError, 'checksum differs'):
                gate.fetch_input(item, self.cache, True)
        self.assertFalse((self.cache / item['sha256']).exists())

    def test_reviewed_patch_still_checks_base_when_result_is_cached(self):
        item, _, expected = self.patched_input()
        (self.cache / item['sha256']).write_bytes(expected)
        (self.cache / item['base']['sha256']).write_bytes(b'tampered base')
        with mock.patch.object(gate, 'HERE', self.root), mock.patch.object(gate.urllib.request, 'urlopen') as network:
            with self.assertRaisesRegex(ValueError, 'checksum differs'):
                gate.fetch_input(item, self.cache, True)
            network.assert_not_called()

    def test_reviewed_patch_path_cannot_escape_repository(self):
        item, _, _ = self.patched_input()
        with mock.patch.object(gate, 'HERE', self.root):
            for label, name in [('parent', '../patch.json'), ('absolute', 'C:/patch.json'), ('backslash', '..\\patch.json')]:
                with self.subTest(case=label):
                    item['patch']['file'] = name
                    with self.assertRaisesRegex(ValueError, 'Unsafe integration patch'):
                        gate.fetch_input(item, self.cache, True)

    def test_reviewed_patch_line_endings_are_explicit_and_hash_bound(self):
        expected = b'begin\r\nnew\r\nend\r\n'
        item, patch, _ = self.patched_input(expected=expected)
        specification = json.loads(patch.read_text('utf-8'))
        specification['line_endings'] = 'crlf'
        patch.write_text(json.dumps(specification), 'utf-8')
        item['patch']['sha256'] = gate.sha(patch.read_bytes())
        with mock.patch.object(gate, 'HERE', self.root):
            self.assertEqual(expected, gate.fetch_input(item, self.cache, True))

    def test_removed_or_disabled_integration_policy_is_rejected(self):
        for value in (None, {}, {**gate.POLICY, 'required': False}, {**gate.POLICY, 'suite': 'optional.py'}):
            with self.subTest(policy=value):
                with self.assertRaisesRegex(ValueError, 'Required addon interoperability'):
                    gate.require_policy({'integration': value})
        gate.require_policy({'integration': dict(gate.POLICY)})

    def test_independent_candidate_selects_affected_contracts_and_no_unrelated_peers(self):
        names=gate.contracts.contract_names('ElvUI_GRM')
        self.assertIn(gate.contracts.SHARED_TEST,names)
        self.assertFalse(any('test_ready_' in n or 'test_cell_' in n or 'test_all_nine_' in n for n in names))
        self.assertNotIn('Mortoizes_RaidFails',gate.contracts.input_products('ElvUI_GRM'))
        self.assertEqual({'Mortoizes_AutoFlood'},gate.contracts.input_products('Mortoizes_AutoFlood'))
        self.assertEqual((gate.contracts.ARCHITECTURE_TEST,),gate.contracts.contract_names('Mortoizes_AutoFlood'))

    def test_peer_release_label_does_not_change_receipt_compatibility(self):
        report=valid_receipt('b'*64)
        for identity in report['inputs'].values():identity['tested_release']='independently-versioned'
        gate.validate_report(report,'b'*64,'ElvUI_GRM')

    def test_unregistered_contract_ownership_blocks_selection(self):
        with mock.patch.object(gate.contracts,'REQUIRED_TESTS',(*gate.contracts.REQUIRED_TESTS,'test_undocumented_business_route')):
            with self.assertRaisesRegex(ValueError,'ownership is not registered'):
                gate.contracts.contract_names('Mortoizes_AutoFlood')

    def test_receipt_for_changed_or_missing_architecture_is_rejected(self):
        for value in (None, '', 'f' * 64):
            report = valid_receipt('b' * 64)
            report['architecture_sha256'] = value
            with self.subTest(checksum=value):
                with self.assertRaisesRegex(ValueError, 'another addon architecture'):
                    gate.validate_report(report, 'b' * 64)

    def test_removed_entire_required_suite_cannot_pass_or_certify(self):
        path = self.root / 'empty.json'
        with mock.patch.object(gate.contracts, 'REQUIRED_TESTS', ()), mock.patch.object(gate.contracts, 'suite', return_value=unittest.TestSuite()):
            with self.assertRaisesRegex(ValueError, 'interoperability failed'):
                gate.execute({}, {}, {}, path)
            report = json.loads(path.read_text('utf-8'))
            self.assertEqual('failed', report['status'])
            self.assertEqual(0, report['tests_run'])
            with self.assertRaisesRegex(ValueError, 'unsuccessful integration'):
                gate.validate_report(valid_receipt('b' * 64))

    def test_tampered_peer_is_rejected_without_replacing_cached_bytes(self):
        data = b'locked peer'
        item = {'sha256': gate.sha(data), 'url': 'https://example.invalid/peer.zip'}
        cached = self.root / item['sha256']
        cached.write_bytes(b'changed peer')
        with mock.patch.object(gate.urllib.request, 'urlopen') as network:
            with self.assertRaisesRegex(ValueError, 'checksum differs'):
                gate.fetch_input(item, self.root)
            network.assert_not_called()
        self.assertEqual(b'changed peer', cached.read_bytes())

    def test_missing_offline_peer_blocks_instead_of_skipping(self):
        with mock.patch.object(gate.urllib.request, 'urlopen') as network:
            with self.assertRaisesRegex(FileNotFoundError, 'Required integration peer'):
                gate.fetch_input({'sha256': 'a' * 64, 'url': 'https://example.invalid/peer.zip'}, self.root, True)
            network.assert_not_called()

    def test_empty_unsafe_case_duplicate_and_crc_broken_installers_are_rejected(self):
        cases = [[], [('../escape.lua', b'payload')], [('C:/escape.lua', b'payload')],
                 [('Root/A.lua', b'a'), ('root/a.LUA', b'b')]]
        for entries in cases:
            data = BytesIO()
            with zipfile.ZipFile(data, 'w') as archive:
                for name, content in entries:
                    archive.writestr(name, content)
            with self.subTest(entries=entries):
                with self.assertRaises(ValueError):
                    gate.installer_files(data.getvalue())
        data = BytesIO()
        with zipfile.ZipFile(data, 'w') as archive:
            archive.writestr('Root/escape.lua', b'payload')
        # Windows ZipInfo normalizes backslashes on construction; mutate the raw archive spelling.
        with self.assertRaisesRegex(ValueError, 'Unsafe or duplicate'):
            gate.installer_files(data.getvalue().replace(b'Root/escape.lua', b'Root\\escape.lua'))
        data = BytesIO()
        with zipfile.ZipFile(data, 'w', compression=zipfile.ZIP_STORED) as archive:
            archive.writestr('Root/a.lua', b'unique_payload')
        damaged = data.getvalue().replace(b'unique_payload', b'broken_payload')
        with self.assertRaisesRegex(ValueError, 'installer CRC'):
            gate.installer_files(damaged)

    def test_changed_peer_lock_unknown_kind_or_absent_candidate_is_rejected(self):
        report = valid_receipt('b' * 64)
        candidate = next(k for k, v in report['inputs'].items() if v['kind'] == 'candidate')
        peer = next(k for k, v in report['inputs'].items() if v['kind'] == 'locked_release')
        gate.validate_report(report, 'b' * 64, candidate)
        for key, update, message in [(peer, {'sha256': 'c' * 64}, 'required lock'),
                                      (peer, {'kind': 'unknown'}, 'required lock'),
                                      (candidate, {'sha256': 'd' * 64}, 'not an integration input')]:
            report = valid_receipt('b' * 64)
            report['inputs'][key].update(update)
            with self.subTest(update=update):
                with self.assertRaisesRegex(ValueError, message):
                    gate.validate_report(report, 'b' * 64)
        with self.assertRaisesRegex(ValueError, 'another addon'):
            gate.validate_report(valid_receipt('b' * 64), 'b' * 64, peer)

    def test_incomplete_candidate_cohort_is_rejected_before_fetching(self):
        lock = json.loads((gate.HERE / 'integration-lock.json').read_text('utf-8'))
        with mock.patch.object(gate, 'fetch_input') as fetch:
            with self.assertRaisesRegex(ValueError, 'all 16'):
                gate.load_inputs(lock, self.root, cohort={})
            fetch.assert_not_called()

    def test_empty_missing_failed_or_skipped_required_tests_cannot_certify_release(self):
        for change in ({'tests': {}}, {'status': 'failed'}, {'skipped': 1}, {'errors': 1}, {'failures': 1}, {'tests_run': 0}):
            with self.subTest(change=change):
                report = valid_receipt('b' * 64)
                report.update(change)
                with self.assertRaises(ValueError):
                    gate.validate_report(report, 'b' * 64)
        report = valid_receipt('b' * 64)
        report['tests'][next(iter(report['tests']))] = 'skipped'
        with self.assertRaisesRegex(ValueError, 'Incomplete required'):
            gate.validate_report(report)

    def test_receipt_is_bound_to_exact_candidate_and_complete_peer_identities(self):
        report = valid_receipt('b' * 64)
        gate.validate_report(report, 'b' * 64)
        with self.assertRaisesRegex(ValueError, 'another installer'):
            gate.validate_report(report, 'c' * 64)
        report['inputs'].pop(next(iter(report['inputs'])))
        with self.assertRaisesRegex(ValueError, 'peer identities'):
            gate.validate_report(report, 'b' * 64)

    def test_ci_runs_required_gate_before_product_tests_and_never_builds_after_failure(self):
        config = {'integration': dict(gate.POLICY), 'tests': [['sentinel_product_test.py']]}
        with mock.patch.object(publication, 'validate_publication'), mock.patch.object(publication, 'load_config', return_value=config), mock.patch.object(publication.subprocess, 'run', side_effect=subprocess.CalledProcessError(1, 'integration')) as run, mock.patch.object(publication, 'build') as build:
            with self.assertRaises(subprocess.CalledProcessError):
                publication.ci(self.root)
            self.assertEqual(1, run.call_count)
            self.assertIn('Development/release_integration.py', run.call_args.args[0])
            build.assert_not_called()

    def test_ci_rejects_removed_policy_before_running_tests_or_build(self):
        with mock.patch.object(publication, 'validate_publication'), mock.patch.object(publication, 'load_config', return_value={'tests': []}), mock.patch.object(publication.subprocess, 'run') as run, mock.patch.object(publication, 'build') as build:
            with self.assertRaisesRegex(ValueError, 'Required addon interoperability'):
                publication.ci(self.root)
            run.assert_not_called()
            build.assert_not_called()

    def test_publish_refuses_missing_integration_evidence_before_release_service_access(self):
        payload = b'fixture installer'
        (self.root / 'Fixture.zip').write_bytes(payload)
        digest = hashlib.sha256(payload).hexdigest()
        (self.root / 'build-manifest.json').write_text(json.dumps({'version': '1.0.0-RC1', 'asset': 'Fixture.zip', 'sha256': digest}), 'utf-8')
        client = mock.Mock()
        with self.assertRaisesRegex(ValueError, 'integration evidence'):
            publish('v1.0.0-RC1', self.root, client)
        self.assertEqual([], client.mock_calls)

    def test_failed_or_stale_receipt_cannot_replace_the_build_manifest(self):
        original = b'original manifest'
        (self.root / 'build-manifest.json').write_bytes(original)
        report = valid_receipt('c' * 64)
        (self.root / 'integration-results.json').write_text(json.dumps(report), 'utf-8')
        with self.assertRaisesRegex(ValueError, 'another installer'):
            gate.attach_evidence({'sha256': 'b' * 64}, self.root)
        self.assertEqual(original, (self.root / 'build-manifest.json').read_bytes())


if __name__ == '__main__':
    unittest.main(verbosity=2)
