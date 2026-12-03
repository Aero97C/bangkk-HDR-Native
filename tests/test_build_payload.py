import hashlib
import importlib.util
from pathlib import Path
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "build_payload", Path(__file__).resolve().parents[1] / "tools" / "build_payload.py"
)
builder = importlib.util.module_from_spec(spec)
spec.loader.exec_module(builder)

def digest(data):
    return hashlib.sha256(data).hexdigest()

class PayloadTests(unittest.TestCase):
    def setUp(self):
        offset = builder.OFFSET
        self.stock = b"\0" * offset + builder.ORIGINAL + b"tail"
        self.expected = self.stock[:offset] + builder.REPLACEMENT + self.stock[offset + 4:]

    def test_unknown_input_rejected(self):
        with self.assertRaisesRegex(ValueError, "Unsupported stock library"):
            builder.reconstruct(self.stock)

    def test_synthetic_reconstruction(self):
        with patch.multiple(builder, STOCK_SHA256=digest(self.stock),
                            PATCHED_SHA256=digest(self.expected)):
            self.assertEqual(builder.reconstruct(self.stock), self.expected)

    def test_wrong_instruction_rejected(self):
        with patch.object(builder, "STOCK_SHA256", digest(self.expected)):
            with self.assertRaisesRegex(ValueError, "Unexpected instruction"):
                builder.reconstruct(self.expected)

    def test_wrong_output_rejected(self):
        with patch.multiple(builder, STOCK_SHA256=digest(self.stock),
                            PATCHED_SHA256="0" * 64):
            with self.assertRaisesRegex(ValueError, "did not match"):
                builder.reconstruct(self.stock)

if __name__ == "__main__":
    unittest.main()
