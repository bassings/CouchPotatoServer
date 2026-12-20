"""Keep patched OS packages in the build and shipped image stages."""

import re
import shlex
from pathlib import Path

import pytest


def _apk_add_commands(stage):
    dockerfile = (Path(__file__).resolve().parents[2] / 'Dockerfile').read_text()
    # Parse executable RUN instructions, excluding comments and other stages.
    stages = re.split(r'^FROM\s+[^\n]+\n', dockerfile, flags=re.MULTILINE)[1:]
    assert len(stages) == 2
    instructions = stages[0 if stage == 'builder' else 1].replace('\\\n', ' ')
    for command in re.findall(r'^RUN\s+([^\n]+)', instructions, flags=re.MULTILINE):
        lexer = shlex.shlex(command, posix=True, punctuation_chars=';&|')
        lexer.whitespace_split = True
        tokens = []
        for token in lexer:
            if token in {';', '&&', '||', '&', '|'}:
                break
            tokens.append(token)
        if tokens[:2] == ['apk', 'add']:
            yield tokens[2:]


@pytest.mark.parametrize(('stage', 'package', 'fixed_version'), [
    ('builder', 'musl', '1.2.6-r3'),
    ('builder', 'musl-utils', '1.2.6-r3'),
    ('runtime', 'musl', '1.2.6-r3'),
    ('runtime', 'musl-utils', '1.2.6-r3'),
    ('runtime', 'libcurl', '8.23.0-r0'),
    ('runtime', 'zlib', '1.4-r0'),
    ('runtime', 'sqlite-libs', '3.54.1-r0'),
    ('runtime', 'libcrypto3', '3.5.9-r1'),
    ('runtime', 'libssl3', '3.5.9-r1'),
])
def test_stages_require_patched_os_packages(stage, package, fixed_version):
    packages = [item for command in _apk_add_commands(stage) for item in command]
    assert f'{package}>={fixed_version}' in packages, (
        f'{stage} must install {package}>={fixed_version}'
    )


def test_runtime_requests_latest_busybox_and_sqlite_from_the_target_repository():
    expected = {
        '--upgrade', 'busybox>=1.38.0-r9', 'busybox-binsh>=1.38.0-r9',
        'ssl_client>=1.38.0-r9', 'sqlite-libs>=3.54.1-r0',
    }
    assert any(expected <= set(args) for args in _apk_add_commands('runtime'))


def test_arm64_fallback_integrity_and_runtime_exclusion():
    import hashlib

    root = Path(__file__).resolve().parents[2]
    bundle = root / 'docker/alpine-arm64'
    manifest = (bundle / 'SHA256SUMS').read_bytes()
    dockerfile = (root / 'Dockerfile').read_text()
    assert f'{hashlib.sha256(manifest).hexdigest()}  SHA256SUMS' in dockerfile
    assert '--exclude=docker/alpine-arm64' in dockerfile
    entries = dict(line.split('  ')[::-1] for line in manifest.decode().splitlines())
    assert set(entries) == {str(p.relative_to(bundle)) for p in bundle.rglob('*') if p.is_file()
                            and p.name != 'SHA256SUMS'}
    for name, digest in entries.items():
        assert hashlib.sha256((bundle / name).read_bytes()).hexdigest() == digest, name
