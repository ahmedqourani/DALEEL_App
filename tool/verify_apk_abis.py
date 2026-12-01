#!/usr/bin/env python3
"""Reject Flutter APKs with incomplete native ABI directories (stdlib only)."""
import argparse
import struct
import zipfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('apk')
parser.add_argument('--expect', default='armeabi-v7a,arm64-v8a,x86_64',
                    help='Comma-separated exact ABI set expected in this APK')
args = parser.parse_args()
expected = set(args.expect.split(','))
machines = {'armeabi-v7a': (1, 40), 'arm64-v8a': (2, 183), 'x86_64': (2, 62)}
with zipfile.ZipFile(args.apk) as apk:
    native = {}
    for name in apk.namelist():
        parts = name.split('/')
        if len(parts) == 3 and parts[0] == 'lib' and parts[2].endswith('.so'):
            native.setdefault(parts[1], []).append(name)
    assert set(native) == expected, f'ABI set mismatch: {set(native)} != {expected}'
    for abi, paths in sorted(native.items()):
        filenames = {p.rsplit('/', 1)[1] for p in paths}
        assert {'libapp.so', 'libflutter.so'} <= filenames, (abi, filenames)
        for path in paths:
            header = apk.read(path)[:20]
            assert header[:4] == b'\x7fELF', path
            endian = '<' if header[5] == 1 else '>'
            assert (header[4], struct.unpack(endian + 'H', header[18:20])[0]) == machines[abi], path
        print(f'{abi}: PASS ({len(paths)} ELF libraries): {", ".join(sorted(filenames))}')
print('PASS: every native ABI has the matching Flutter engine and application.')
