import json
from pathlib import Path
import sys
import unittest
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1] / "apps/executor/integrations"
sys.path.insert(0, str(ROOT))
import deploy


class ManifestTests(unittest.TestCase):
    def test_inactive_without_mapping(self):
        with patch.object(deploy, "credential") as read, patch.object(deploy, "client") as client:
            deploy.main(ROOT)
            read.assert_not_called()
            client.assert_not_called()

    @patch("deploy.http.client.HTTPSConnection")
    def test_org_before_mutations(self, https):
        for org, role in [("other", "owner"), ("org", "member"), ("org", "owner")]:
            conn = https.return_value
            conn.reset_mock()
            response = conn.getresponse.return_value
            response.status = 200
            response.read.return_value = json.dumps(dict(organization=org, role=role)).encode()
            if (org, role) == ("org", "owner"):
                deploy.client("org", "test")("/apps")
                self.assertEqual(conn.request.call_args.args[:2], ("GET", "/api/organizations/org/apps"))
            else:
                with self.assertRaises(SystemExit):
                    deploy.client("org", "test")
                self.assertEqual(conn.request.call_count, 1)
            self.assertEqual(conn.request.call_args_list[0].args[:2], ("GET", "/api/context"))
            https.assert_called_with(deploy.HOST, timeout=90)


OWNER = "organization:org"


class ReaderTests(unittest.TestCase):
    def setUp(self):
        self.config = json.loads((ROOT / "apps.json").read_text())
        self.spec = self.config["apps"]["crawl4ai"]
        self.mapping = dict(app="app_a", account="create")
        self.desired = {p.name: p.read_text() for p in (ROOT / "crawl4ai").iterdir() if p.is_file()}
        self.app = dict(id="app_a", owner=OWNER, code="code_a", name="Crawl4AI", slug="crawl4ai",
                        activeVersion="v1")
        self.source = dict(id="v1", owner=OWNER, code="code_a", canEdit=True,
                           revision=dict(code="code_a", commit="c1"), files=[
                               dict(path=k, content=v) for k, v in self.desired.items()])
        self.release = dict(version=dict(id="v1", sourceCommit="c1", code="code_a", owner=OWNER))

        self.account = dict(id="acc_a", owner=OWNER, provider="prv_a", label="Crawl4AI (GitOps)",
                            method="bearerToken")
        self.links = [dict(requirement="crawl4ai", account=self.account, signIn=dict(state="saved"))]
        self.detail = dict(account=self.account, canManage=True, apps=[self.app])

    def deploy(self, api):
        return deploy.deploy(api, OWNER, "crawl4ai", self.spec, self.mapping, self.desired)

    def test_create_and_verify(self):
        self.mapping["app"] = "create"
        api = Mock(side_effect=[[], dict(self.app, activeVersion=None), self.source,
                                self.release, self.source])
        self.assertEqual(self.deploy(api), "app_a")
        api.assert_any_call("/apps/app_a/deploy", {"commit": "c1"})
        api.assert_called_with("/apps/app_a/source")

    def test_no_rebuild(self):
        api = Mock(side_effect=[[self.app], self.source, self.source])
        self.deploy(api)
        self.assertTrue(all(len(item.args) == 1 for item in api.call_args_list))

    def test_compare_and_swap_reject_stale_readback(self):
        self.desired["reader.ts"] = "changed"
        update = dict(revision=dict(code="code_a", commit="c2"), removed=dict(count=0))
        self.release["version"].update(id="v2", sourceCommit="c2")
        api = Mock(side_effect=[[self.app], self.source, self.source, [], update, self.release, self.source])
        with self.assertRaises(SystemExit):
            self.deploy(api)
        self.assertEqual(api.call_args_list[4].args[1]["expected"], "c1")
        api.assert_any_call("/apps/app_a/deploy", {"commit": "c2"})

    def test_refuse_unmanaged_workspace(self):
        for workspace in [dict(self.source, files=[]), dict(self.source, canEdit=False),
                          dict(self.source, revision=dict(code="code_other", commit="c1")),
                          dict(self.source, files=[dict(path=k, content=v.replace("homelab", "other"))
                                                   for k, v in self.desired.items()])]:
            api = Mock(side_effect=[[self.app], workspace, self.source])
            with self.assertRaises(SystemExit):
                self.deploy(api)
            self.assertTrue(all(len(item.args) == 1 for item in api.call_args_list))

    def test_no_implicit_adoption_or_fallback(self):
        for wanted, listed in [("create", [self.app]), ("app_a", []), ("app_b", [self.app]),
                               ("app_a", [dict(self.app, owner="organization:other")]),
                               ("app_a", [dict(self.app, name="Other")]),
                               ("app_a", [self.app, dict(self.app, id="app_b")])]:
            self.mapping["app"] = wanted
            api = Mock(return_value=listed)
            with self.assertRaises(SystemExit):
                self.deploy(api)
            api.assert_called_once_with("/apps")

    def test_other_source_app_without_credentials(self):
        spec = dict(self.spec, name="Example", files={k: k for k in self.desired})
        del spec["account"]
        self.config.update(apps={"example": spec}, mappings={"example": {"app": "app_b"}})
        api = Mock(side_effect=[[dict(self.app, id="app_b", slug="example", name="Example")],
                                self.source, self.source])
        with patch.object(deploy, "credential", side_effect=["org", "pat"]), \
                patch.object(deploy, "client", return_value=api):
            deploy.provision(self.config, ROOT / "crawl4ai")
        api.assert_called_with("/apps/app_b/source")

    def test_invalid_mapping_or_mount_before_network(self):
        self.config["mappings"]["crawl4ai"] = self.mapping
        for key, value in [("files", {"index.ts": "../other", "package.json": "package.json"}),
                           ("url", "https://example.invalid"), ("managedBy", "mismatch")]:
            bad = dict(self.config, apps={"crawl4ai": dict(self.spec, **{key: value})})
            with patch.object(deploy, "client") as client, self.assertRaises(SystemExit):
                deploy.provision(bad, ROOT / "crawl4ai")
            client.assert_not_called()

    def test_refuse_arbitrary_secret_or_destination(self):
        account = self.spec["account"]
        for change in [dict(fields={"token": "EXECUTOR_ACCESS_TOKEN"}), dict(host="wrong.invalid"),
                       dict(fields={"token": "../other"}), dict(fields={})]:
            with patch.object(deploy, "credential") as read, self.assertRaises(SystemExit):
                deploy.static_fields("crawl4ai", dict(account, **change))
            read.assert_not_called()

    def test_explicit_adoption_of_unmarked_source(self):
        commit = "1" * 40
        workspace = dict(self.source, revision=dict(code="code_a", commit=commit), files=[
            dict(path=k, content=v.replace("homelab", "other")) for k, v in self.desired.items()])
        for pinned in ["2" * 40, commit]:
            self.mapping["adoptCommit"] = pinned
            api = Mock(side_effect=[[self.app], workspace, self.source, [],
                                    dict(revision=dict(code="code_a", commit="c2"), removed=dict(count=0))])
            if pinned == commit:
                self.deploy(api)
                self.assertEqual(api.call_args_list[-1].args[1]["expected"], commit)
            else:
                with self.assertRaises(SystemExit):
                    self.deploy(api)
                self.assertEqual(api.call_count, 2)

    def connection(self, existing=None):
        definition = dict(name="Crawl4AI", hosts=[deploy.SERVICE], auth={"bearerToken": {"type": "secrets"}})
        return dict(id="con_a", owner=OWNER, state=dict(status="pending"),
                    target=dict(app="app_a", name="Crawl4AI", requirement="crawl4ai"),
                    reconnectAccount=existing, provider=dict(id="prv_a", definition=definition))

    def link(self, api, expected="create"):
        return deploy.link(api, OWNER, "app_a", self.spec, expected, {"token": "test-value"}, self.desired)

    def test_link_and_refresh(self):
        for existing in ([], self.links):
            conn = self.connection(self.account if existing else None)
            before = [existing, self.detail] if existing else [existing]
            api = Mock(side_effect=before + [conn, self.source, self.account, self.links, self.detail])
            self.assertEqual(self.link(api, "acc_a" if existing else "create"), "acc_a")
            api.assert_any_call("/apps/app_a/accounts/app/crawl4ai/connections",
                                {"account": "acc_a"} if existing else {})
            api.assert_any_call("/connections/con_a/submit", {"method": "bearerToken",
                                "label": "Crawl4AI (GitOps)", "fields": {"token": "test-value"}})
            api.assert_called_with("/accounts/acc_a")

    def test_never_submit_to_wrong_provider(self):
        conn = self.connection()
        conn["provider"]["definition"]["hosts"].append("wrong.invalid")
        for response in [conn, dict(self.connection(), owner="other"), self.connection(self.account),
                         dict(self.connection(), target={})]:
            api = Mock(side_effect=[[], response])
            with self.assertRaises(SystemExit):
                self.link(api)
            self.assertNotIn("test-value", str(api.call_args_list))

    def test_no_submit_after_active_source_change(self):
        api = Mock(side_effect=[[], self.connection(), dict(self.source, files=[])])
        with self.assertRaises(SystemExit):
            self.link(api)
        self.assertNotIn("test-value", str(api.call_args_list))

    def test_refuse_shared_or_unmapped_account(self):
        shared = dict(self.detail, apps=[self.app, dict(self.app, id="app_b")])
        for expected in ["create", "acc_b", "acc_a"]:
            api = Mock(side_effect=[self.links, shared])
            with self.assertRaises(SystemExit):
                self.link(api, expected)
            self.assertTrue(all(len(item.args) == 1 for item in api.call_args_list))

    def test_create_from_flat_manifest_and_link(self):
        self.config["mappings"]["crawl4ai"] = dict(app="create", account="create")
        secrets = {"EXECUTOR_ORGANIZATION": "org", "EXECUTOR_ACCESS_TOKEN": "owner-pat-example",
                   "CRAWL4AI_API_TOKEN": "test-value"}
        api = Mock(side_effect=[[], dict(self.app, activeVersion=None), self.source,
                                self.release, self.source, [], self.connection(), self.source,
                                self.account, self.links, self.detail])
        with patch.object(deploy, "credential", side_effect=secrets.__getitem__), \
                patch.object(deploy, "client", return_value=api) as client:
            deploy.provision(self.config, ROOT / "crawl4ai")
        client.assert_called_once_with("org", "owner-pat-example")
        self.assertNotIn("owner-pat-example", str(api.call_args_list))
        self.assertEqual(api.call_args_list[8].args[1]["fields"], {"token": "test-value"})
        api.assert_called_with("/accounts/acc_a")

    def test_invalid_activation_rejected_before_credentials(self):
        for mapping in [{"app": "app_a"}, {"app": "create", "account": "acc_a"},
                        {"app": "app_", "account": "create"}, {"app": "../other", "account": "create"}]:
            self.config["mappings"]["crawl4ai"] = mapping
            with patch.object(deploy, "credential") as read, patch.object(deploy, "client"), \
                    self.assertRaises(SystemExit):
                deploy.provision(self.config, ROOT / "crawl4ai")
            read.assert_not_called()

    def test_mapped_account_checked_before_source_write(self):
        self.desired["index.ts"] = "changed"
        api = Mock(side_effect=[[self.app], self.source, self.source, self.links])
        with self.assertRaises(SystemExit):
            self.deploy(api)
        self.assertTrue(all(len(item.args) == 1 for item in api.call_args_list))

    def test_duplicate_mapping_rejected(self):
        hook = unittest.mock.MagicMock()
        (hook / "apps.json").read_text.return_value = (
            '{"version":1,"apps":{},"mappings":{"x":{}},"mappings":{}}')
        with self.assertRaises(SystemExit):
            deploy.main(hook)
