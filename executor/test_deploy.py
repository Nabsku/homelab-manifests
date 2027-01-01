from pathlib import Path
import sys
import unittest
from unittest.mock import Mock

ROOT = Path(__file__).resolve().parents[1] / "apps/executor/integrations"
sys.path.insert(0, str(ROOT))
import deploy


class ReaderTests(unittest.TestCase):
    def setUp(self):
        self.desired = {p.name: p.read_text() for p in (ROOT / "crawl4ai").iterdir() if p.is_file()}
        self.app = dict(id="app_a", name="Crawl4AI", slug="crawl4ai", activeVersion="v1")
        self.source = dict(id="v1", revision=dict(commit="c1"), files=[
            dict(path=k, content=v) for k, v in self.desired.items()])
        self.connection = dict(id="con_a", target=dict(app="app_a", name="Crawl4AI", requirement="crawl4ai"),
                               reconnectAccount=None, provider=dict(definition=dict(
                                   name="Crawl4AI", hosts=[deploy.SERVICE], auth={"bearerToken": {}})))
        self.account = dict(id="acc_a", label=deploy.LABEL, method="bearerToken")
        self.links = [dict(requirement="crawl4ai", account=self.account, signIn=dict(state="saved"))]

    def test_create_and_verify(self):
        api = Mock(side_effect=[[], dict(self.app, activeVersion=None), self.source,
                                dict(version=dict(id="v1", sourceCommit="c1")), self.source])
        self.assertEqual(deploy.deploy(api, self.desired), "app_a")
        api.assert_any_call("/apps/app_a/deploy", {"commit": "c1"})
        api.assert_called_with("/apps/app_a/source")

    def test_no_rebuild(self):
        api = Mock(side_effect=[[self.app], self.source, self.source])
        deploy.deploy(api, self.desired)
        self.assertTrue(all(len(item.args) == 1 for item in api.call_args_list))

    def test_compare_and_swap_reject_stale_readback(self):
        api = Mock(side_effect=[[self.app], self.source, dict(revision=dict(commit="c2")), self.source,
                                dict(version=dict(id="v2", sourceCommit="c2")), self.source])
        with self.assertRaises(SystemExit):
            deploy.deploy(api, {**self.desired, "reader.ts": "changed"})
        self.assertEqual(api.call_args_list[2].args[1]["expected"], "c1")
        api.assert_any_call("/apps/app_a/deploy", {"commit": "c2"})

    def test_refuse_unmanaged_workspace(self):
        api = Mock(side_effect=[[self.app], dict(self.source, files=[])])
        with self.assertRaises(SystemExit):
            deploy.deploy(api, self.desired)

    def test_link_and_refresh(self):
        for existing in ([], self.links):
            conn = dict(self.connection, reconnectAccount=self.account if existing else None)
            api = Mock(side_effect=[existing, conn, self.account, self.links])
            deploy.link(api, "app_a", "test-value")
            self.assertEqual(api.call_args_list[1].args[1], {"account": "acc_a"} if existing else {})
            api.assert_called_with("/apps/app_a/accounts/app")

    def test_never_submit_to_wrong_provider(self):
        self.connection["provider"]["definition"]["hosts"].append("wrong.invalid")
        api = Mock(side_effect=[[], self.connection])
        with self.assertRaises(SystemExit):
            deploy.link(api, "app_a", "test-value")
        self.assertNotIn("test-value", str(api.call_args_list))
