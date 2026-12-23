import os
import unittest
from unittest.mock import patch

import prerequisites as gate


class Prerequisites(unittest.TestCase):
    def setUp(self):
        self.run = dict(id=1, run_attempt=1, conclusion="success", event="push", head_sha="reviewed")
        self.step = dict(name="Infisical prerequisites ready", conclusion="success")
        self.tree = dict(truncated=False, tree=[
            dict(path=path, sha="unchanged") for path in
            ("terraform/infisical", "terraform/zitadel/oidc-folders.json", ".github/workflows/infisical.yml")
        ])
        self.responses = {
            "actions/workflows/infisical.yml/runs?branch=main&per_page=1": dict(workflow_runs=[self.run]),
            "actions/runs/1/attempts/1/jobs": dict(jobs=[dict(steps=[self.step])]),
            "git/trees/reviewed?recursive=1": self.tree,
            "git/trees/current?recursive=1": self.tree,
            "git/ref/heads/main": dict(object=dict(sha="current")),
        }
        self.enterContext(patch.object(gate, "github", side_effect=self.responses.__getitem__))

    @patch.dict(os.environ, ACTION="plan")
    def test_plans_do_not_require_approval(self):
        gate.main()

    @patch.dict(os.environ, ACTION="apply", RUN_NAME="apply", RUN_UID="uid")
    def test_apply_after_unrelated_commit(self):
        apply = dict(metadata=dict(uid="uid"), spec=dict(action="apply", artifact=dict(run="plan"),
                                                         layer=dict(revision="current")))
        plan = dict(spec=dict(action="plan", layer=dict(name="zitadel")),
                    status=dict(state="Succeeded", commit="current"))
        runs = "apis/config.terraform.padok.cloud/v1alpha1/namespaces/burrito-services/terraformruns/"
        responses = {runs + "apply": apply, runs + "plan": plan}
        with patch.object(gate, "kubernetes", side_effect=responses.__getitem__):
            gate.main()
            apply["metadata"]["uid"] = "replacement"
            with self.assertRaisesRegex(SystemExit, "owned"):
                gate.main()
            apply["metadata"]["uid"] = "uid"
            plan["status"]["commit"] = "old"
            with self.assertRaisesRegex(SystemExit, "matching"):
                gate.main()

    @patch.dict(os.environ, ACTION="apply", RUN_NAME="", RUN_UID="")
    def test_missing_owner(self):
        with self.assertRaisesRegex(SystemExit, "owner"):
            gate.main()

    def test_pending_or_failed(self):
        for conclusion in (None, "failure"):
            self.run.update(conclusion=conclusion, status="waiting")
            with self.assertRaisesRegex(SystemExit, "reconcile"):
                gate.check("current")

    def test_preview_only(self):
        self.step["conclusion"] = "skipped"
        with self.assertRaisesRegex(SystemExit, "No completed"):
            gate.check("current")

    def test_changed_inputs(self):
        for item in self.tree["tree"]:
            changed = [dict(x, sha="changed") if x == item else x for x in self.tree["tree"]]
            self.responses["git/trees/current?recursive=1"] = dict(truncated=False, tree=changed)
            with self.assertRaisesRegex(SystemExit, "inputs changed"):
                gate.check("current")

    def test_stale_plan(self):
        with self.assertRaisesRegex(SystemExit, "Stale"):
            gate.check("reviewed")
