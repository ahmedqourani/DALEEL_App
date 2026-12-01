#!/usr/bin/env python3
"""Offline tests for iOS source prep. Synthetic data only, no Firebase access."""
from __future__ import annotations

import base64
import copy
import importlib.util
import os
from pathlib import Path
import plistlib
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import prepare_ios
import verify_unsigned_ipa

# Deliberately synthetic, not any real project's credentials or app registration.
FIXTURE = {
    'BUNDLE_ID': prepare_ios.BUNDLE_ID,
    'PROJECT_ID': prepare_ios.PROJECT_ID,
    'GOOGLE_APP_ID': '1:123456789:ios:synthetic001',
    'API_KEY': 'synthetic-test-value-not-a-key',
    'CLIENT_ID': '123456789-synthetic.apps.googleusercontent.com',
    'REVERSED_CLIENT_ID': 'com.googleusercontent.apps.123456789-synthetic',
    'IS_SIGNIN_ENABLED': True,
}


def device_binary(platform=2, cpu=0x0100000C):
    command = struct.pack('<6I', 0x32, 24, platform, 0x000F0000, 0x001A0000, 0)
    return struct.pack('<8I', 0xFEEDFACF, cpu, 0, 2, 1, len(command), 0, 0) + command


class FirebasePreparationTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.environment = patch.dict(os.environ, {}, clear=True)
        self.environment.start()

    def tearDown(self):
        self.environment.stop()
        self.temp.cleanup()

    def write_config(self, config=None):
        target = self.root/'ios/Runner/GoogleService-Info.plist'
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(plistlib.dumps(config or FIXTURE))
        return target

    def test_valid_config_creates_settings_without_modifying_original(self):
        original = self.write_config()
        before = original.read_bytes()
        prepare_ios.prepare(self.root)
        settings = (self.root/'ios/Flutter/DalilFirebase.xcconfig').read_text()
        self.assertIn(FIXTURE['CLIENT_ID'], settings)
        self.assertIn(FIXTURE['REVERSED_CLIENT_ID'], settings)
        self.assertEqual(original.read_bytes(), before)

    def test_absent_config_fails_clearly(self):
        with self.assertRaisesRegex(ValueError, 'Missing ios/Runner'):
            prepare_ios.prepare(self.root)
        self.assertFalse((self.root/'ios/Flutter/DalilFirebase.xcconfig').exists())

    def test_wrong_bundle_is_rejected_case_sensitively(self):
        config = dict(FIXTURE, BUNDLE_ID='com.swapit.swapapp')
        self.write_config(config)
        with self.assertRaisesRegex(ValueError, 'bundle ID'):
            prepare_ios.prepare(self.root)

    def test_wrong_project_is_rejected(self):
        config = dict(FIXTURE, PROJECT_ID='another-project')
        with self.assertRaisesRegex(ValueError, 'project'):
            prepare_ios.validate_config(plistlib.dumps(config))

    def test_android_app_id_is_rejected(self):
        config = dict(FIXTURE, GOOGLE_APP_ID='1:123456789:android:synthetic001')
        with self.assertRaisesRegex(ValueError, 'iOS Firebase app ID'):
            prepare_ios.validate_config(plistlib.dumps(config))

    def test_missing_google_client_is_rejected(self):
        config = dict(FIXTURE)
        config.pop('CLIENT_ID')
        with self.assertRaisesRegex(ValueError, 'missing CLIENT_ID'):
            prepare_ios.validate_config(plistlib.dumps(config))

    def test_reversed_client_mismatch_is_rejected(self):
        config = dict(FIXTURE, REVERSED_CLIENT_ID='com.googleusercontent.apps.wrong')
        with self.assertRaisesRegex(ValueError, 'does not match CLIENT_ID'):
            prepare_ios.validate_config(plistlib.dumps(config))

    def test_disabled_sign_in_is_rejected(self):
        config = dict(FIXTURE, IS_SIGNIN_ENABLED=False)
        with self.assertRaisesRegex(ValueError, 'disabled'):
            prepare_ios.validate_config(plistlib.dumps(config))

    def test_xcconfig_injection_is_rejected(self):
        config = dict(FIXTURE, CLIENT_ID='bad\nOTHER_FLAG = YES.apps.googleusercontent.com')
        with self.assertRaisesRegex(ValueError, 'valid Google'):
            prepare_ios.validate_config(plistlib.dumps(config))

    def test_bad_plist_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'valid plist'):
            prepare_ios.validate_config(b'not a plist')

    def test_ci_base64_config_is_supported(self):
        os.environ['GOOGLE_SERVICE_INFO_PLIST_BASE64'] = base64.b64encode(plistlib.dumps(FIXTURE)).decode()
        prepare_ios.prepare(self.root)
        self.assertEqual(plistlib.loads((self.root/'ios/Runner/GoogleService-Info.plist').read_bytes()), FIXTURE)

    def test_ci_base64_invalid_is_rejected(self):
        os.environ['GOOGLE_SERVICE_INFO_PLIST_BASE64'] = 'invalid@@base64'
        with self.assertRaisesRegex(ValueError, 'invalid base64'):
            prepare_ios.prepare(self.root)
        self.assertFalse((self.root/'ios/Runner/GoogleService-Info.plist').exists())

    def test_check_only_has_no_writes(self):
        os.environ['GOOGLE_SERVICE_INFO_PLIST_BASE64'] = base64.b64encode(plistlib.dumps(FIXTURE)).decode()
        prepare_ios.prepare(self.root, check_only=True)
        self.assertEqual(list(self.root.rglob('*')), [])


class BinaryAuditTests(unittest.TestCase):
    def test_device_arm64_is_accepted(self):
        verify_unsigned_ipa.verify_device_binary(device_binary())

    def test_arm64_simulator_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'device platform'):
            verify_unsigned_ipa.verify_device_binary(device_binary(platform=7))

    def test_x86_simulator_is_rejected(self):
        with self.assertRaisesRegex(ValueError, 'ARM64'):
            verify_unsigned_ipa.verify_device_binary(device_binary(cpu=0x01000007))

    def test_truncated_binary_is_rejected(self):
        with self.assertRaises(ValueError):
            verify_unsigned_ipa.verify_device_binary(device_binary()[:-10])

    def test_ipa_structure_and_config_are_checked(self):
        with tempfile.TemporaryDirectory() as folder:
            output = Path(folder)/'synthetic.ipa'
            prefix = 'Payload/Runner.app/'
            info = {
                'CFBundleIdentifier': prepare_ios.BUNDLE_ID,
                'CFBundleDisplayName': 'دليل',
                'CFBundleSupportedPlatforms': ['iPhoneOS'],
                'MinimumOSVersion': '15.0',
                'CFBundleExecutable': 'Runner',
                'GIDClientID': FIXTURE['CLIENT_ID'],
                'CFBundleURLTypes': [{'CFBundleURLSchemes': [FIXTURE['REVERSED_CLIENT_ID']]}],
                'NSCameraUsageDescription': 'Synthetic fixture purpose.',
                'NSPhotoLibraryUsageDescription': 'Synthetic fixture purpose.',
                'FirebaseMessagingAutoInitEnabled': False,
            }
            with zipfile.ZipFile(output, 'w') as archive:
                archive.writestr(prefix+'Info.plist', plistlib.dumps(info))
                archive.writestr(prefix+'GoogleService-Info.plist', plistlib.dumps(FIXTURE))
                executable = zipfile.ZipInfo(prefix+'Runner')
                executable.external_attr = 0o100755 << 16
                archive.writestr(executable, device_binary())
                archive.writestr(prefix+'Frameworks/App.framework/App', b'synthetic-fixture')
                archive.writestr(prefix+'Frameworks/Flutter.framework/Flutter', b'synthetic-fixture')
            self.assertEqual(len(verify_unsigned_ipa.audit(output)), 64)


if __name__ == '__main__':
    unittest.main(verbosity=2)
