"""Mandatory installer-cohort integration gate. No missing/failed/skipped pass."""
from pathlib import Path, PurePosixPath
from io import BytesIO, StringIO
import argparse
import hashlib
import json
import os
import re
import tempfile
import unittest
import urllib.request
import zipfile
import integration_contracts as contracts

HERE = Path(__file__).resolve().parent
POLICY = {'required': True, 'suite': 'Development/release_integration.py', 'lock': 'Development/integration-lock.json', 'architecture': 'Development/integration-architecture.json', 'selection': 'candidate_contracts', 'schema': 2}


def architecture_sha():
    return sha((HERE / 'integration-architecture.json').read_bytes())


def sha(data):
    return hashlib.sha256(data).hexdigest()


def require_policy(config):
    if config.get('integration') != POLICY:
        raise ValueError('Required addon interoperability gate is missing or changed')


def verify_bytes(data, expected):
    if not isinstance(expected, str) or len(expected) != 64 or sha(data) != expected:
        raise ValueError('Integration input checksum differs')
    return data


def fetch_input(item, cache, offline=False):
    # A reviewed local compatibility patch is part of the locked input, even
    # when its resulting bytes are already cached. Never bypass its evidence.
    if 'patch' in item:
        patch = item['patch']
        name = patch['file']
        if not isinstance(name, str) or not name or '\\' in name or ':' in name or PurePosixPath(name).is_absolute() or '..' in PurePosixPath(name).parts:
            raise ValueError('Unsafe integration patch path')
        path = (HERE / name).resolve()
        if not path.is_relative_to(HERE.resolve()):
            raise ValueError('Unsafe integration patch path')
        specification = json.loads(verify_bytes(path.read_bytes(), patch['sha256']).decode('utf-8'))
        if specification.get('schema') != 1 or not specification.get('replacements'):
            raise ValueError('Invalid integration patch specification')
        base = item.get('base')
        if not isinstance(base, dict) or 'patch' in base:
            raise ValueError('Invalid integration patch base')
        data = fetch_input(base, cache, offline)
        for replacement in specification['replacements']:
            old = replacement['old'].encode('utf-8')
            new = replacement['new'].encode('utf-8')
            if not old or data.count(old) != 1:
                raise ValueError('Integration patch must match exactly once')
            data = data.replace(old, new, 1)
        endings = specification.get('line_endings', 'preserve')
        if endings in ('lf', 'crlf'):
            data = data.replace(b'\r\n', b'\n')
            if endings == 'crlf':
                data = data.replace(b'\n', b'\r\n')
        elif endings != 'preserve':
            raise ValueError('Invalid integration patch line endings')
        verify_bytes(data, item['sha256'])
        cached = cache / item['sha256']
        if cached.exists():
            verify_bytes(cached.read_bytes(), item['sha256'])
        else:
            cache.mkdir(parents=True, exist_ok=True)
            cached.write_bytes(data)
        return data
    path = cache / item['sha256']
    if path.exists():
        return verify_bytes(path.read_bytes(), item['sha256'])
    if offline:
        raise FileNotFoundError('Required integration peer is missing: ' + item['url'])
    with urllib.request.urlopen(item['url'], timeout=30) as response:
        data = response.read(150 * 1024 * 1024 + 1)
    if len(data) > 150 * 1024 * 1024:
        raise ValueError('Integration input exceeds size limit')
    verify_bytes(data, item['sha256'])
    cache.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return data


def installer_files(data):
    with zipfile.ZipFile(BytesIO(data)) as archive:
        if archive.testzip():
            raise ValueError('Invalid integration installer CRC')
        result = {}
        folded = set()
        for info in archive.infolist():
            if info.is_dir():
                continue
            name = info.orig_filename
            if '\\' in name or name.startswith('/') or ':' in name or '..' in PurePosixPath(name).parts or name.casefold() in folded:
                raise ValueError('Unsafe or duplicate integration installer member')
            folded.add(name.casefold())
            result[name] = archive.read(info)
        if not result:
            raise ValueError('Empty integration installer')
        return result


def load_inputs(lock, cache, candidate=None, cohort=None, offline=False, subject=None):
    products = lock.get('products', {})
    if lock.get('schema') != 1 or len(products) != 16 or not set(contracts.WHISPER).issubset(products) or 'Mortoizes_RaidFails' not in products:
        raise ValueError('Incomplete required release cohort lock')
    if cohort is not None and set(cohort) != set(products):
        raise ValueError('Candidate cohort must contain all 16 products')
    combined, identities = {}, {}
    for addon in sorted(contracts.input_products(subject)):
        item=products[addon]
        if cohort is not None:
            data = Path(cohort[addon]).read_bytes()
            kind = 'candidate'
        elif candidate is not None and addon == candidate[0]:
            data = candidate[1]
            kind = 'candidate'
        else:
            data = fetch_input(item, cache, offline)
            kind = 'locked_release'
        payload = installer_files(data)
        overlap = set(payload).intersection(combined)
        if overlap:
            raise ValueError('Integration addon roots overlap: ' + ','.join(sorted(overlap)[:3]))
        combined.update(payload)
        releases=sorted({m[1].decode('utf-8').strip() for name,body in payload.items() if name.count('/')==1 and name.endswith('.toc') for m in re.finditer(rb'^##\s*Version:\s*(.+)$',body,re.M)})
        identities[addon] = {'sha256': sha(data), 'kind': kind, 'reference_release': item['version'], 'archive_releases': releases,
                             'roots': sorted({name.split('/')[0] for name in payload if name.count('/')==1 and name.endswith('.toc')})}
    external = {name: fetch_input(item, cache, offline) for name, item in lock.get('external', {}).items() if name in contracts.external_names(subject)}
    if set(external) != contracts.external_names(subject):
        raise ValueError('Required Cell integration inputs are missing')
    return combined, external, identities


class RecordedResult(unittest.TextTestResult):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.outcomes = {}

    def startTest(self, test):
        self.outcomes[test._testMethodName] = 'running'
        super().startTest(test)

    def addSuccess(self, test):
        self.outcomes[test._testMethodName] = 'passed'
        super().addSuccess(test)

    def addFailure(self, test, err):
        self.outcomes[test._testMethodName] = 'failed'
        super().addFailure(test, err)

    def addError(self, test, err):
        self.outcomes[test._testMethodName] = 'error'
        super().addError(test, err)

    def addSkip(self, test, reason):
        self.outcomes[test._testMethodName] = 'skipped'
        super().addSkip(test, reason)

    def addSubTest(self, test, subtest, err):
        if err is not None:
            self.outcomes[test._testMethodName] = 'failed'
        super().addSubTest(test, subtest, err)


def execute(files, external, identities, report_path, candidate_sha=None, subject=None):
    output = StringIO()
    runner = unittest.TextTestRunner(stream=output, verbosity=2, resultclass=RecordedResult)
    result = runner.run(contracts.suite(files, external, subject, identities.get(subject,{}).get('roots')))
    expected = set(contracts.contract_names(subject))
    passed = bool(expected) and result.wasSuccessful() and not result.skipped and set(result.outcomes) == expected and all(v == 'passed' for v in result.outcomes.values()) and result.testsRun == len(expected)
    report = {'schema': 1, 'status': 'passed' if passed else 'failed', 'candidate_sha256': candidate_sha,
              'subject': subject, 'selection': 'candidate_contracts' if subject else 'complete_audit',
              'architecture_sha256': architecture_sha(),
              'inputs': identities, 'tests': result.outcomes, 'tests_run': result.testsRun,
              'external': {name: sha(data) for name, data in external.items()},
              'failures': len(result.failures), 'errors': len(result.errors), 'skipped': len(result.skipped),
              'native_client_tested': False, 'runner_output': output.getvalue()}
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + '\n', 'utf-8')
    print(output.getvalue())
    if not passed:
        raise ValueError('Required addon interoperability failed: ' + str(report_path))
    return report


def validate_report(report, expected_sha=None, expected_addon=None):
    if report.get('architecture_sha256') != architecture_sha():
        raise ValueError('Integration result belongs to another addon architecture')
    subject=report.get('subject')
    required=contracts.contract_names(subject)
    if expected_addon is not None and subject != expected_addon:
        raise ValueError('Integration candidate belongs to another addon')
    if not required or report.get('schema') != 1 or report.get('status') != 'passed' or report.get('tests_run') != len(required):
        raise ValueError('Missing or unsuccessful integration result')
    if set(report.get('tests', {})) != set(required) or any(v != 'passed' for v in report['tests'].values()):
        raise ValueError('Incomplete required integration tests')
    if any(report.get(k) != 0 for k in ('failures', 'errors', 'skipped')):
        raise ValueError('Integration failures, errors or skips cannot release')
    lock = json.loads((HERE / 'integration-lock.json').read_text('utf-8'))
    products = lock['products']
    if set(report.get('inputs', {})) != contracts.input_products(subject) or any(not re.fullmatch(r'[0-9a-f]{64}', v.get('sha256', '')) for v in report['inputs'].values()):
        raise ValueError('Missing integration peer identities')
    for name, identity in report['inputs'].items():
        if identity.get('kind') not in ('candidate', 'locked_release') or identity['kind'] == 'locked_release' and identity['sha256'] != products[name]['sha256']:
            raise ValueError('Integration peer differs from required lock')
    external = {name: item['sha256'] for name, item in lock['external'].items() if name in contracts.external_names(subject)}
    if report.get('external') != external:
        raise ValueError('Integration external peer identities differ')
    if expected_sha is not None and report.get('candidate_sha256') != expected_sha:
        raise ValueError('Integration result belongs to another installer')
    if expected_sha is not None and not any(v.get('kind') == 'candidate' and v['sha256'] == expected_sha for v in report['inputs'].values()):
        raise ValueError('Candidate installer was not an integration input')
    if expected_addon is not None:
        identity = report['inputs'].get(expected_addon, {})
        if identity.get('sha256') != expected_sha or identity.get('kind') != 'candidate':
            raise ValueError('Integration candidate belongs to another addon')


def attach_evidence(manifest, dist):
    path = dist / 'integration-results.json'
    report = json.loads(path.read_text('utf-8'))
    validate_report(report, manifest['sha256'], manifest.get('addon'))
    manifest['integration'] = {'schema': 1, 'receipt': path.name, 'sha256': sha(path.read_bytes())}
    (dist / 'build-manifest.json').write_text(json.dumps(manifest, indent=2) + '\n', 'utf-8')


def require_evidence(manifest, dist):
    proof = manifest.get('integration', {})
    if proof.get('schema') != 1 or proof.get('receipt') != 'integration-results.json':
        raise ValueError('Required integration evidence is missing')
    path = dist / proof['receipt']
    report = json.loads(verify_bytes(path.read_bytes(), proof.get('sha256')).decode('utf-8'))
    validate_report(report, manifest['sha256'], manifest.get('addon'))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--repo', type=Path, default=HERE.parent)
    parser.add_argument('--cache', type=Path, default=Path(os.environ.get('WOTLK_INTEGRATION_CACHE', str(Path(tempfile.gettempdir()) / 'wotlk-release-integration'))))
    parser.add_argument('--offline', action='store_true', default=os.environ.get('WOTLK_INTEGRATION_OFFLINE') == '1')
    parser.add_argument('--cohort', type=Path)
    parser.add_argument('--all-contracts', action='store_true', help='Complete ecosystem audit; not an individual release receipt')
    parser.add_argument('--report', type=Path)
    args = parser.parse_args()
    import publication
    config = publication.load_config(args.repo)
    require_policy(config)
    lock = json.loads((args.repo / POLICY['lock']).read_text('utf-8'))
    candidate = publication.archive_bytes(publication.payloads(args.repo, config))
    cohort = json.loads(args.cohort.read_text('utf-8')) if args.cohort else None
    subject=None if args.all_contracts or cohort else config['addon']
    files, external, identities = load_inputs(lock, args.cache, (config['addon'], candidate), cohort, args.offline, subject)
    execute(files, external, identities, args.report or args.repo / 'dist/integration-results.json', sha(candidate) if subject else None, subject)


if __name__ == '__main__':
    main()
