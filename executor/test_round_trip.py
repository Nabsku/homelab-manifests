import tempfile
import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "apps/executor/bootstrap"))
from verify import verify


class HandoffTests(unittest.TestCase):
    def test_round_trip_requires_both_values_and_exact_match(self):
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "source"
            runtime = Path(tmp) / "runtime"
            source.mkdir()
            runtime.mkdir()
            for key in ("EXECUTOR_ORGANIZATION", "EXECUTOR_ACCESS_TOKEN"):
                (source / key).write_text(key)
                (runtime / key).write_text(key)
            verify(source, runtime)
            for key in source.iterdir():
                readback = runtime / key.name
                readback.write_text("unrelated-value")
                with self.assertRaises(SystemExit) as failure:
                    verify(source, runtime)
                self.assertNotIn("unrelated-value", str(failure.exception))
                key.write_bytes(b"")
                readback.write_bytes(b"")
                with self.assertRaises(SystemExit):
                    verify(source, runtime)
                key.write_text(key.name)
                readback.write_text(key.name)
