#!/usr/bin/env python3
"""Audit a device-only, unsigned Payload IPA. Does not sign or install it."""
from __future__ import annotations

import argparse
import hashlib
from pathlib import Path
import plistlib
import struct
import sys
import zipfile

from prepare_ios import BUNDLE_ID, validate_config


def verify_device_binary(data: bytes) -> None:
    if len(data) < 32 or data[:4] != b'\xcf\xfa\xed\xfe':
        raise ValueError('Runner must be a thin 64-bit Mach-O device executable.')
    header = struct.unpack_from('<8I', data)
    if header[1] != 0x0100000C or header[3] != 2:
        raise ValueError('Runner is not an ARM64 executable.')
    count, size = header[4], header[5]
    if count > 4096 or 32 + size > len(data):
        raise ValueError('Invalid Mach-O load commands.')
    offset = 32
    platforms = []
    for _ in range(count):
        if offset + 8 > 32 + size:
            raise ValueError('Truncated Mach-O command.')
        command, command_size = struct.unpack_from('<2I', data, offset)
        if command_size < 8 or offset + command_size > 32 + size:
            raise ValueError('Invalid Mach-O command size.')
        if command == 0x32:  # LC_BUILD_VERSION, platform=2 is a real iOS device.
            if command_size < 24:
                raise ValueError('Invalid LC_BUILD_VERSION.')
            platforms.append(struct.unpack_from('<I', data, offset + 8)[0])
        offset += command_size
    if platforms != [2]:
        raise ValueError('Runner is not built for the iPhoneOS device platform (expected platform 2).')


def audit(path: Path) -> str:
    with zipfile.ZipFile(path) as archive:
        if archive.testzip() is not None:
            raise ValueError('IPA ZIP CRC check failed.')
        names = set(archive.namelist())
        prefix = 'Payload/Runner.app/'
        info = plistlib.loads(archive.read(prefix + 'Info.plist'))
        if info.get('CFBundleIdentifier') != BUNDLE_ID:
            raise ValueError('Wrong IPA bundle ID.')
        if info.get('CFBundleDisplayName') != 'دليل':
            raise ValueError('Wrong IPA display name.')
        if 'iPhoneOS' not in info.get('CFBundleSupportedPlatforms', []):
            raise ValueError('Simulator IPA is not allowed.')
        if tuple(int(x) for x in info.get('MinimumOSVersion', '0').split('.')) < (15, 0):
            raise ValueError('IPA minimum iOS version is below 15.0.')
        if prefix + 'embedded.mobileprovision' in names:
            raise ValueError('Expected an unsigned artifact without a provisioning profile.')
        config = validate_config(archive.read(prefix + 'GoogleService-Info.plist'))
        if info.get('GIDClientID') != config['CLIENT_ID']:
            raise ValueError('Google Sign-In client ID was not resolved into the built Info.plist.')
        schemes = [scheme for group in info.get('CFBundleURLTypes', []) for scheme in group.get('CFBundleURLSchemes', [])]
        if config['REVERSED_CLIENT_ID'] not in schemes:
            raise ValueError('Google Sign-In URL scheme was not resolved into the IPA.')
        if info.get('FirebaseMessagingAutoInitEnabled') is not False:
            raise ValueError('FCM auto-init must remain disabled for this local-alert-only iOS build.')
        if info.get('UIBackgroundModes'):
            raise ValueError('Unexpected background modes in local-alert-only build.')
        for key in ('NSCameraUsageDescription', 'NSPhotoLibraryUsageDescription'):
            if not info.get(key):
                raise ValueError(f'Missing permission purpose string: {key}')
        executable = info.get('CFBundleExecutable', '')
        if not executable or '/' in executable or executable in ('.', '..'):
            raise ValueError('Invalid executable name.')
        entry = archive.getinfo(prefix + executable)
        if not (entry.external_attr >> 16) & 0o111:
            raise ValueError('Runner executable permissions were lost while packaging.')
        verify_device_binary(archive.read(entry))
        if prefix + 'Frameworks/App.framework/App' not in names or prefix + 'Frameworks/Flutter.framework/Flutter' not in names:
            raise ValueError('Missing compiled Flutter frameworks.')
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('ipa', type=Path)
    args = parser.parse_args()
    try:
        digest = audit(args.ipa)
    except (OSError, ValueError, KeyError, zipfile.BadZipFile) as exc:
        print(f'IPA audit failed: {exc}', file=sys.stderr)
        return 1
    print(f'Unsigned iPhoneOS ARM64 IPA structure verified: {args.ipa.name}')
    print(f'SHA256: {digest}')
    print('Signing and a physical iPhone test are still required. This is not an install-ready IPA.')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
