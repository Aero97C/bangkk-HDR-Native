import hashlib
from io import BytesIO
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_payload
import package_module


def shell(script, *args):
    return subprocess.run(["sh", "-c", script, "test", *map(str, args)],
                          cwd=ROOT, capture_output=True, text=True)


class InstallerTests(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.directory = Path(tmp.name)
        self.source = self.directory / "vendor.so"
        self.dest = self.directory / "module.so"
        self.stock = b"x" * build_payload.OFFSET + build_payload.ORIGINAL + b"tail"
        self.expected = self.stock[:build_payload.OFFSET] + build_payload.REPLACEMENT + b"tail"

    def stage(self, content, output_hash=None, stock_hash=None):
        self.source.write_bytes(content)
        return shell('. module/common.sh; STOCK=$3; PATCH=$4; stage_library "$1" "$2"',
                     self.source, self.dest,
                     stock_hash or hashlib.sha256(self.stock).hexdigest(),
                     output_hash or hashlib.sha256(self.expected).hexdigest())

    def test_stock_install_uses_an_independent_copy(self):
        ret = self.stage(self.stock)
        self.assertEqual(ret.returncode, 0, ret.stderr)
        self.assertEqual(self.dest.read_bytes(), self.expected)
        self.assertEqual(self.source.read_bytes(), self.stock)

    def test_upgrade_accepts_exact_active_library(self):
        ret = self.stage(self.expected)
        self.assertEqual(ret.returncode, 0, ret.stderr)
        self.assertEqual(self.dest.read_bytes(), self.expected)

    def test_unknown_or_truncated_input_leaves_no_payload(self):
        self.assertNotEqual(self.stage(self.stock[:-1]).returncode, 0)
        self.assertEqual(list(self.directory.iterdir()), [self.source])

    def test_wrong_instruction_or_output_hash_leaves_no_payload(self):
        for source, expected in [(self.expected, "0" * 64), (self.stock, "f" * 64)]:
            with self.subTest(expected=expected):
                ret = self.stage(source, expected, hashlib.sha256(source).hexdigest())
                self.assertNotEqual(ret.returncode, 0)
                self.assertEqual(list(self.directory.iterdir()), [self.source])

    def test_existing_output_is_preserved(self):
        self.dest.write_bytes(b"existing")
        self.assertNotEqual(self.stage(self.stock).returncode, 0)
        self.assertEqual(self.dest.read_bytes(), b"existing")
        self.assertEqual(sorted(self.directory.iterdir()), sorted([self.dest, self.source]))

    def test_existing_directory_is_not_an_output(self):
        self.dest.mkdir()
        self.assertNotEqual(self.stage(self.stock).returncode, 0)
        self.assertEqual(list(self.dest.iterdir()), [])

    def test_target_guards(self):
        panel = self.directory / "panelName"
        legacy = self.directory / "legacy"
        panel_name = "tm_nt37703_U8_1080x2400_655_dsc_vdo"
        fp = "motorola/bangkk_g/bangkk:15/V1TCS35H.88-16-8/2762f-8b2b3d:user/release-keys"
        good = ["bangkk", "37", "17.0", fp, panel_name]
        script = """
            . module/common.sh
            device=$1 sdk=$2 rom=$3 vendor=$4 PANEL=$5 LEGACY=$6
            getprop() {
              case "$1" in
                ro.product.device) echo "$device";;
                ro.build.version.sdk) echo "$sdk";;
                ro.crdroid.version) echo "$rom";;
                ro.vendor.build.fingerprint) echo "$vendor";;
                *) return 1;;
              esac
            }
            supported_device && legacy_disabled
        """
        def check(values):
            panel.write_text(values[-1] + "\n")
            return shell(script, *values[:-1], panel, legacy).returncode

        self.assertEqual(check(good), 0)
        for i in range(len(good)):
            invalid = good.copy()
            invalid[i] = "other"
            with self.subTest(index=i):
                self.assertNotEqual(check(invalid), 0)
        legacy.mkdir()
        self.assertNotEqual(check(good), 0)
        (legacy / "disable").touch()
        self.assertEqual(check(good), 0)

    def test_shell_pins_match_the_python_builder_and_xml(self):
        ret = shell('. module/common.sh; printf "%s\\n" "$STOCK" "$PATCH" "$XML"')
        xml = (ROOT / "module/payload/display_port_129.xml").read_bytes()
        self.assertEqual(ret.stdout.splitlines(), [build_payload.STOCK_SHA256,
                         build_payload.PATCHED_SHA256, hashlib.sha256(xml).hexdigest()])


class PackageTests(unittest.TestCase):
    def test_public_download_matches_sources_and_checksum(self):
        name = package_module.release_name()
        download = ROOT / "downloads" / name
        data = download.read_bytes()
        self.assertEqual(data, package_module.package_bytes())
        digest = hashlib.sha256(data).hexdigest()
        self.assertEqual((download.parent / (name + ".sha256")).read_text(),
                         f"{digest}  {name}\n")

    def test_archive_layout_permissions_and_proprietary_exclusions(self):
        allowed = {"module.prop", "customize.sh", "service.sh", "activate.sh",
                   "common.sh", "payload/display_port_129.xml"}
        with ZipFile(BytesIO(package_module.package_bytes())) as archive:
            self.assertIsNone(archive.testzip())
            self.assertEqual(set(archive.namelist()), allowed)
            for info in archive.infolist():
                mode = info.external_attr >> 16 & 0o777
                self.assertEqual(mode, 0o755 if info.filename in {"service.sh", "activate.sh"} else 0o644)
                self.assertEqual(archive.read(info), (ROOT / "module" / info.filename).read_bytes())

    def test_android_scripts_parse_and_unknown_option_stops_before_setup(self):
        for path in (ROOT / "module").glob("*.sh"):
            with self.subTest(script=path.name):
                subprocess.run(["sh", "-n", str(path)], check=True)
        ret = shell('sh module/activate.sh --unknown')
        self.assertEqual(ret.returncode, 2)
        self.assertIn("Usage", ret.stderr)

    def test_worker_refuses_missing_pending_transaction(self):
        with TemporaryDirectory() as tmp:
            # Run the worker in an empty state directory. Its first operation
            # after validating the pending marker would query Android properties.
            directory = Path(tmp)
            worker = directory / "activate.sh"
            worker.write_text((ROOT / "module/activate.sh").read_text().replace(
                "BASE=/data/adb/g84-hdr-v2", 'BASE=$(dirname "$0")'))
            (directory / "common.sh").write_bytes((ROOT / "module/common.sh").read_bytes())
            ret = shell('sh "$1" --worker', worker)
            self.assertEqual(ret.returncode, 1)
            self.assertEqual(ret.stderr, "")


if __name__ == "__main__":
    unittest.main()
