from pathlib import Path
import plistlib
import tempfile
import unittest

from verify_ios_purpose_strings import check, main

THIN_64 = bytes.fromhex("cffaedfe")
UNIVERSAL = bytes.fromhex("cafebabe")


def write_bundle(root, info, binaries):
    root.mkdir(parents=True, exist_ok=True)
    with (root / "Info.plist").open("wb") as file:
        plistlib.dump(info, file)
    for name, content in binaries.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content)


class PurposeStringTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.app = Path(self.directory.name) / "Runner.app"

    def tearDown(self):
        self.directory.cleanup()

    def test_location_request_without_its_key_fails(self):
        write_bundle(self.app, {"CFBundleExecutable": "Runner"},
                     {"Runner": THIN_64 + b"\0DKCameraLocationManager\0requestWhenInUseAuthorization\0"})
        _, _, problems = check(self.app)
        self.assertEqual(len(problems), 1)
        self.assertIn("NSLocationWhenInUseUsageDescription", problems[0])
        self.assertIn("Runner", problems[0])
        with self.assertRaises(SystemExit):
            main(["verify", str(self.app)])

    def test_location_request_with_its_key_passes(self):
        write_bundle(self.app, {"NSLocationWhenInUseUsageDescription": "Shown when you scan."},
                     {"Runner": THIN_64 + b"requestWhenInUseAuthorization"})
        count, report, problems = check(self.app)
        self.assertEqual((count, problems), (1, []))
        self.assertIn("present for requestWhenInUseAuthorization", report[0])

    def test_frameworks_are_scanned_and_linking_alone_is_fine(self):
        write_bundle(self.app, {}, {
            "Runner": THIN_64 + b"CLLocationManager",
            "Frameworks/Picker.framework/Picker": UNIVERSAL + b"requestAlwaysAuthorization",
        })
        _, _, problems = check(self.app)
        self.assertEqual(len(problems), 1)
        self.assertIn("NSLocationAlwaysAndWhenInUseUsageDescription", problems[0])
        self.assertIn("Frameworks/Picker.framework/Picker", problems[0])

    def test_an_extension_needs_the_key_in_its_own_bundle(self):
        write_bundle(self.app, {"NSLocationWhenInUseUsageDescription": "app only"},
                     {"Runner": THIN_64})
        write_bundle(self.app / "PlugIns/Share.appex", {},
                     {"Share": THIN_64 + b"requestWhenInUseAuthorization"})
        _, _, problems = check(self.app)
        self.assertEqual(len(problems), 1)
        self.assertIn("PlugIns/Share.appex/Share", problems[0])

    def test_text_files_naming_the_selector_are_ignored(self):
        write_bundle(self.app, {}, {
            "Runner": THIN_64,
            "notes.txt": b"requestWhenInUseAuthorization",
        })
        self.assertEqual(check(self.app)[2], [])

    def test_a_folder_without_binaries_fails_closed(self):
        write_bundle(self.app, {}, {"readme.txt": b"no code"})
        with self.assertRaises(SystemExit):
            check(self.app)
        with self.assertRaises(SystemExit):
            main(["verify", str(Path(self.directory.name) / "missing.app")])


if __name__ == "__main__":
    unittest.main()
