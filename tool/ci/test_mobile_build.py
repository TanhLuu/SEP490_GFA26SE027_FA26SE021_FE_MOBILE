"""Offline tests for CI configuration and APK packaging; no real secrets or SDK required."""

import base64
import hashlib
import json
from pathlib import Path
import re
import tempfile
import unittest

from mobile_build import BuildConfigurationError, cleanup, package, prepare


PACKAGE_NAME = "vn.bizconnect.bizconnect_mobile"
COMMIT = "a" * 40
FAKE_KEYSTORE = b"synthetic-keystore-for-helper-tests"


def firebase_configuration(package_name=PACKAGE_NAME):
    return {
        "project_info": {
            "project_number": "1234567890",
            "project_id": "integration-firebase",
            "storage_bucket": "integration-firebase.appspot.com",
        },
        "client": [
            {
                "client_info": {
                    "mobilesdk_app_id": "1:1234567890:android:abcdef",
                    "android_client_info": {"package_name": package_name},
                },
                "api_key": [{"current_key": "synthetic-android-client-key"}],
            }
        ],
        "configuration_version": "1",
    }


def read_java_properties(path):
    """Decode values as Java Properties.load(InputStream), independently of the writer."""

    def unescape(value):
        def replace(match):
            escaped = match.group(1)
            if escaped.startswith("u"):
                return chr(int(escaped[1:], 16))
            return {"n": "\n", "r": "\r", "t": "\t", "f": "\f"}.get(
                escaped, escaped
            )

        return re.sub(r"\\(u[0-9a-fA-F]{4}|.)", replace, value)

    values = {}
    for line in path.read_bytes().decode("iso-8859-1").splitlines():
        if not line or line.lstrip().startswith(("#", "!")):
            continue
        key, value = line.split("=", 1)
        values[unescape(key.strip())] = unescape(value)
    return values


class MobileBuildTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.workspace = Path(directory.name)
        (self.workspace / "android/app").mkdir(parents=True)
        (self.workspace / "pubspec.yaml").write_text(
            "name: integration_mobile\nversion: 1.2.3+4\n", encoding="utf-8"
        )
        self.env = {
            "API_GATEWAY_URL": "https://gateway.integration.test/",
            "GOOGLE_SERVICES_JSON": json.dumps(firebase_configuration()),
            "GITHUB_SHA": COMMIT,
            "MOBILE_BUILD_NUMBER": "7",
        }

    def release_environment(self):
        return {
            **self.env,
            "ANDROID_KEYSTORE_BASE64": base64.b64encode(FAKE_KEYSTORE).decode("ascii"),
            "ANDROID_KEYSTORE_PASSWORD": "synthetic-store-password",
            "ANDROID_KEY_PASSWORD": "synthetic-key-password",
            "ANDROID_KEY_ALIAS": "integration-upload",
        }

    def files(self):
        return {
            str(path.relative_to(self.workspace)): path.read_bytes()
            for path in self.workspace.rglob("*")
            if path.is_file()
        }

    def assert_rejected_without_writes(self, env, mode="debug", sensitive=()):
        before = self.files()
        with self.assertRaises(BuildConfigurationError) as raised:
            prepare(self.workspace, mode, env)
        self.assertEqual(self.files(), before, "Validation failure wrote workspace files")
        for value in sensitive:
            self.assertNotIn(value, str(raised.exception))

    def test_debug_configuration_normalizes_origin_and_uses_pubspec_version(self):
        config = prepare(self.workspace, "debug", self.env)
        self.assertEqual(config["mode"], "debug")
        self.assertEqual(config["gateway_url"], "https://gateway.integration.test")
        self.assertEqual(config["version_name"], "1.2.3")
        self.assertEqual(config["version_code"], 7)
        self.assertEqual(config["commit_sha"], COMMIT)
        self.assertEqual(config["firebase_project_id"], "integration-firebase")
        generated = self.workspace / "android/app/google-services.json"
        self.assertEqual(json.loads(generated.read_text(encoding="utf-8")), firebase_configuration())
        self.assertIn("android/app/google-services.json", config["owned_files"])
        self.assertTrue((self.workspace / ".artifacts/mobile-ci/build-config.json").is_file())

    def test_debug_accepts_local_http_but_release_requires_https(self):
        env = {**self.env, "API_GATEWAY_URL": "http://10.0.2.2:5001/"}
        config = prepare(self.workspace, "debug", env)
        self.assertEqual(config["gateway_url"], "http://10.0.2.2:5001")
        cleanup(self.workspace, config)
        self.assert_rejected_without_writes(
            {**self.release_environment(), "API_GATEWAY_URL": env["API_GATEWAY_URL"]},
            mode="release",
        )

    def test_missing_or_unsafe_gateway_origin_fails_before_file_creation(self):
        invalid = [
            "",
            "ftp://gateway.integration.test",
            "https://operator:secret-at-origin@gateway.integration.test",
            "https://gateway.integration.test/api",
            "https://gateway.integration.test/?token=secret-query-value",
            "https://gateway.integration.test/#secret-fragment-value",
            "/relative-origin",
        ]
        for value in invalid:
            with self.subTest(origin=value):
                self.assert_rejected_without_writes(
                    {**self.env, "API_GATEWAY_URL": value},
                    sensitive=("secret-at-origin", "secret-query-value", "secret-fragment-value"),
                )

    def test_android_configuration_is_required_and_private_admin_json_is_rejected(self):
        invalid = [
            "",
            "malformed JSON with PRIVATE_MARKER_NO_LOG",
            json.dumps(firebase_configuration("com.other.application")),
            json.dumps({"project_info": {"project_id": "integration-firebase"}, "client": []}),
            json.dumps({"type": "service_account", "private_key": "PRIVATE_MARKER_NO_LOG"}),
            json.dumps({**firebase_configuration(), "private_key": "PRIVATE_MARKER_NO_LOG"}),
        ]
        for value in invalid:
            with self.subTest(configuration=value[:30]):
                self.assert_rejected_without_writes(
                    {**self.env, "GOOGLE_SERVICES_JSON": value},
                    sensitive=("PRIVATE_MARKER_NO_LOG",),
                )

    def test_commit_build_number_and_offset_validation_happen_before_writes(self):
        cases = [
            ("GITHUB_SHA", ""),
            ("GITHUB_SHA", "not-a-commit"),
            ("MOBILE_BUILD_NUMBER", "0"),
            ("MOBILE_BUILD_NUMBER", "-1"),
            ("MOBILE_BUILD_NUMBER", "not-a-number"),
            ("ANDROID_VERSION_CODE_OFFSET", "-1"),
            ("ANDROID_VERSION_CODE_OFFSET", "not-a-number"),
            ("MOBILE_BUILD_NUMBER", "2100000001"),
        ]
        for key, value in cases:
            with self.subTest(key=key, value=value):
                self.assert_rejected_without_writes({**self.env, key: value})

    def test_release_version_and_build_offset_are_explicit(self):
        config = prepare(
            self.workspace,
            "release",
            {**self.release_environment(), "MOBILE_RELEASE_VERSION": "v2.3.4", "ANDROID_VERSION_CODE_OFFSET": "1000"},
        )
        self.assertEqual(config["version_name"], "2.3.4")
        self.assertEqual(config["version_code"], 1007)
        self.assertEqual(config["release_tag"], "v2.3.4")
        cleanup(self.workspace, config)
        self.assert_rejected_without_writes(
            {**self.release_environment(), "MOBILE_RELEASE_VERSION": "not-a-version"},
            mode="release",
        )

    def test_release_requires_every_signing_input_and_valid_base64_before_writing(self):
        complete = self.release_environment()
        keys = [
            "ANDROID_KEYSTORE_BASE64",
            "ANDROID_KEYSTORE_PASSWORD",
            "ANDROID_KEY_PASSWORD",
            "ANDROID_KEY_ALIAS",
        ]
        for key in keys:
            with self.subTest(missing=key):
                env = {**complete, key: ""}
                self.assert_rejected_without_writes(
                    env, mode="release", sensitive=(complete["ANDROID_KEYSTORE_PASSWORD"], complete["ANDROID_KEY_PASSWORD"])
                )
        self.assert_rejected_without_writes(
            {**complete, "ANDROID_KEYSTORE_BASE64": "this is not base64!"},
            mode="release",
        )

    def test_signing_properties_round_trip_special_characters_without_leaking_secrets(self):
        env = {
            **self.release_environment(),
            "ANDROID_KEYSTORE_PASSWORD": "  store:=\\secret\nMật khẩu",
            "ANDROID_KEY_PASSWORD": "key\\password\t=\r\né",
            "ANDROID_KEY_ALIAS": "upload:ñ=release",
        }
        config = prepare(self.workspace, "release", env)
        props = read_java_properties(self.workspace / "android/key.properties")
        self.assertEqual(props["storePassword"], env["ANDROID_KEYSTORE_PASSWORD"])
        self.assertEqual(props["keyPassword"], env["ANDROID_KEY_PASSWORD"])
        self.assertEqual(props["keyAlias"], env["ANDROID_KEY_ALIAS"])
        keystore = self.workspace / ".artifacts/mobile-ci/signing/upload.jks"
        self.assertEqual(keystore.read_bytes(), FAKE_KEYSTORE)
        declared = Path(props["storeFile"])
        if not declared.is_absolute():
            declared = self.workspace / "android/app" / declared
        self.assertEqual(declared.resolve(), keystore.resolve())
        public_config = json.dumps(config, ensure_ascii=False)
        saved_config = json.loads(
            (self.workspace / ".artifacts/mobile-ci/build-config.json").read_text(encoding="utf-8")
        )
        public_config += json.dumps(saved_config, ensure_ascii=False)
        self.assertNotIn(env["ANDROID_KEYSTORE_PASSWORD"], public_config)
        self.assertNotIn(env["ANDROID_KEY_PASSWORD"], public_config)
        self.assertNotIn(env["ANDROID_KEYSTORE_BASE64"], public_config)

    def test_existing_local_firebase_configuration_survives_cleanup(self):
        file = self.workspace / "android/app/google-services.json"
        original = (json.dumps(firebase_configuration(), indent=4) + "\n").encode("utf-8")
        file.write_bytes(original)
        env = dict(self.env)
        del env["GOOGLE_SERVICES_JSON"]
        config = prepare(self.workspace, "debug", env)
        self.assertNotIn("android/app/google-services.json", config["owned_files"])
        cleanup(self.workspace, config)
        self.assertEqual(file.read_bytes(), original)
        cleanup(self.workspace, config)
        self.assertEqual(file.read_bytes(), original)

    def test_package_requires_a_built_apk(self):
        config = prepare(self.workspace, "debug", self.env)
        with self.assertRaises(BuildConfigurationError):
            package(self.workspace, config)

    def test_package_contains_only_apk_and_public_metadata_and_survives_cleanup(self):
        env = self.release_environment()
        config = prepare(self.workspace, "release", env)
        source = self.workspace / "build/app/outputs/flutter-apk/app-release.apk"
        source.parent.mkdir(parents=True)
        content = b"PK\x03\x04synthetic-apk-contents"
        source.write_bytes(content)
        result = package(self.workspace, config)
        output = Path(result["package_dir"])
        apk = Path(result["apk_path"])
        metadata = Path(result["metadata_path"])
        digest = hashlib.sha256(content).hexdigest()
        self.assertEqual(result["sha256"], digest)
        self.assertEqual(apk.read_bytes(), content)
        self.assertEqual(metadata.name, "release.json")
        self.assertEqual({path.name for path in output.iterdir()}, {apk.name, "release.json"})
        public = json.loads(metadata.read_text(encoding="utf-8"))
        serialized = json.dumps(public)
        self.assertIn(digest, serialized)
        self.assertIn(COMMIT, serialized)
        self.assertNotIn(env["ANDROID_KEYSTORE_PASSWORD"], serialized)
        self.assertNotIn(env["ANDROID_KEY_PASSWORD"], serialized)
        self.assertNotIn(env["ANDROID_KEYSTORE_BASE64"], serialized)
        self.assertNotIn("synthetic-android-client-key", serialized)
        self.assertNotIn("GOOGLE_SERVICES_JSON", serialized)
        cleanup(self.workspace, config)
        self.assertTrue(apk.is_file())
        self.assertTrue(metadata.is_file())
        self.assertTrue((self.workspace / "pubspec.yaml").is_file())
        for relative in config["owned_files"]:
            self.assertFalse((self.workspace / relative).exists(), relative)


if __name__ == "__main__":
    unittest.main()
