"""Failure evidence must be safe to publish even when controller output is not."""

import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from run import failure_report


class Evidence(unittest.TestCase):
    def test_only_controller_states_and_warning_categories_survive(self) -> None:
        condition = {"type": "Ready", "status": "False", "message": "user data"}
        machine = {"kind": "Machine", "status": {"conditions": [condition]}, "spec": {"bootstrap": "private"}}
        warning = {"kind": "Event", "type": "Warning", "message": "credential", "reason": "FailedCreate"}
        events = [
            warning | {"involvedObject": {"kind": "Secret"}},
            warning | {"involvedObject": {"kind": "Machine", "name": "private"}},
            warning | {"involvedObject": {"kind": "Pod"}, "reason": "user data"},
        ]
        responses = [json.dumps({"items": items}).encode() for items in ([machine], events)]
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory, "outputs")
            config = Path(directory, "config")
            config.write_text("private kubeconfig")
            with (
                patch.dict(os.environ, KUBECONFIG=str(config), GITHUB_OUTPUT=str(output)),
                patch("run.tempfile.mkdtemp", return_value=directory),
                patch("run.subprocess.check_output", side_effect=responses),
            ):
                failure_report("cluster")
            path = Path(output.read_text().strip().removeprefix("failure="))
            self.assertEqual(
                json.loads(path.read_text()),
                {
                    "stage": "cluster",
                    "conditions": [["Machine", "Ready", "False"]],
                    "warnings": [["Machine", "FailedCreate"], ["Pod", "Other"]],
                    "unavailable": [],
                },
            )
