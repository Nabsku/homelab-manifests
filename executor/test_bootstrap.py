from io import BytesIO
import json
from pathlib import Path
import sys
import unittest
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "apps/executor/integrations"))
import bootstrap
import deploy


OWNER = "automation@example.org"
ADMIN = "yannick@example.org"
CONFIG = dict(owner_email=OWNER, admin_email=ADMIN, organization_name="Lab")
FRESH = dict(CONFIG, fresh=True)
ADOPT = dict(CONFIG, adoption=dict(organization_id="org1", owner_user_id="bot"))
PASSWORD = "test-password"


class BootstrapTests(unittest.TestCase):
    def setUp(self):
        self.save = Mock()
        self.calls = []
        self.settings = dict(setup=True, sso=True)
        self.user = dict(id="bot", email=OWNER)
        self.org = dict(id="org1", name="Lab")
        self.members = [dict(id="m1", organizationId="org1", userId="bot", user=self.user, role="owner")]
        self.invites = []
        self.keys = []
        self.http = patch("http.client.HTTPSConnection").start()
        self.addCleanup(patch.stopall)
        self.conn = self.http.return_value
        self.conn.getresponse.side_effect = self.respond

    def respond(self):
        method, url, data, headers = self.conn.request.call_args.args
        path = url.removeprefix("/api/auth/")
        body = json.loads(data) if data else None
        self.calls.append((path, body))
        response = BytesIO(json.dumps(self.route(path, body)).encode())
        response.status = 200
        login = path in ("sign-in/email", "self-host/setup")
        response.getheaders = lambda: [("Set-Cookie", "sid=test; Secure; HttpOnly")] if login else []
        self.assertEqual(headers["Origin"], "https://" + deploy.HOST)
        self.assertNotIn("Authorization", headers)
        if not login and path != "self-host/config":
            self.assertEqual(headers["Cookie"], "sid=test")
        return response

    def route(self, path, body):
        if path == "self-host/config":
            return self.settings
        if path == "self-host/setup":
            self.settings["setup"] = False
            return dict(status=True)
        if path == "sign-in/email":
            return dict(user=self.user)
        if path == "get-session":
            return dict(user=self.user, session=dict(activeOrganizationId="org1"))
        if path == "organization/list":
            return [self.org]
        if path.startswith("organization/list-members?organizationId=org1&"):
            return dict(members=self.members, total=len(self.members))
        if path == "organization/list-invitations?organizationId=org1":
            return self.invites
        if path == "organization/update-member-role":
            target, = [m for m in self.members if m["id"] == body["memberId"]]
            target["role"] = body["role"]
            return target
        if path == "organization/invite-member":
            self.invites.append(dict(body, status="pending", expiresAt="2999-01-01T00:00:00Z"))
            return self.invites[-1]
        if path.startswith("api-key/list?"):
            return dict(apiKeys=self.keys, total=len(self.keys))
        if path == "api-key/create":
            self.keys.append(dict(body, enabled=True))
            return dict(self.keys[-1], key="exp_test")
        self.fail("Unexpected request: " + path)

    def test_explicit_intent_and_unambiguous_state(self):
        for setup, config in [(True, CONFIG), (True, dict(CONFIG, fresh=1)),
                              (True, ADOPT), (False, FRESH), (False, CONFIG),
                              (True, dict(ADOPT, fresh=True)), (None, FRESH),
                              (0, ADOPT), (False, dict(CONFIG, adoption={}))]:
            with self.subTest(setup=setup, config=config), self.assertRaises(SystemExit):
                self.settings["setup"] = setup
                bootstrap.bootstrap(config, PASSWORD, self.save)
        self.assertTrue(all(path == "self-host/config" for path, _ in self.calls))
        self.save.assert_not_called()

    def test_setup_invites_admin_and_saves_org_only_key_once(self):
        bootstrap.bootstrap(FRESH, PASSWORD, self.save)
        self.assertEqual(self.http.call_args.args, (deploy.HOST,))
        writes = [(p, b) for p, b in self.calls if b is not None]
        self.assertEqual([p for p, _ in writes],
                         ["self-host/setup", "organization/invite-member", "api-key/create"])
        self.assertEqual(writes[0][1], dict(email=OWNER, password=PASSWORD,
                                            organizationName="Lab", name="Executor Automation"))
        self.assertEqual(writes[1][1], dict(organizationId="org1", email=ADMIN, role="admin"))
        self.assertEqual(writes[2][1]["metadata"], {"organization": "org1"})
        self.save.assert_called_once_with("org1", "exp_test")
        with self.assertRaises(SystemExit):
            bootstrap.bootstrap(ADOPT, PASSWORD, self.save)
        self.assertEqual((len(self.invites), len(self.keys)), (1, 1))
        self.save.assert_called_once()

    def test_sso_member_promoted_once_without_new_token(self):
        bootstrap.bootstrap(FRESH, PASSWORD, self.save)
        self.members.append(dict(id="m2", organizationId="org1", userId="human",
                                 user=dict(email=ADMIN.upper()), role="member"))
        for _ in range(2):
            bootstrap.bootstrap(dict(ADOPT, admin_only=True), PASSWORD, self.save)
        self.assertEqual(self.members[-1]["role"], "admin")
        self.assertEqual([body for path, body in self.calls if "update-member-role" in path],
                         [dict(memberId="m2", organizationId="org1", role="admin")])
        self.assertEqual((len(self.invites), len(self.keys)), (1, 1))
        self.save.assert_called_once()

    def test_never_change_owner_or_promote_ambiguous_member(self):
        self.settings["setup"] = False
        for role, count in [("owner", 1), ("other", 1), ("member", 2)]:
            self.members[1:] = [dict(id="m2", organizationId="org1", userId="human",
                                     user=dict(email=ADMIN), role=role)] * count
            with self.subTest(role=role), self.assertRaises(SystemExit):
                bootstrap.bootstrap(ADOPT, PASSWORD, self.save)
        self.assertFalse(any(path.startswith("organization/") and body for path, body in self.calls))
        self.save.assert_not_called()

    def test_bad_inputs_never_contact_executor(self):
        for config in [dict(FRESH, owner_email=ADMIN.upper()), dict(FRESH, admin_email=""),
                       dict(FRESH, organization_name=" "), dict(ADOPT, admin_only="false"),
                       dict(ADOPT, adoption={"organization_id": "org1"})]:
            with self.assertRaises(SystemExit):
                bootstrap.bootstrap(config, PASSWORD, self.save)
        with self.assertRaises(SystemExit):
            bootstrap.bootstrap(FRESH, PASSWORD, None)
        self.http.assert_not_called()

    def test_initialized_requires_exact_owner_org_and_role_before_writes(self):
        self.settings["setup"] = False
        for change in [dict(owner_user_id="another"), dict(organization_id="another")]:
            with self.assertRaises(SystemExit):
                bootstrap.bootstrap(dict(ADOPT, adoption=dict(ADOPT["adoption"], **change)),
                                    PASSWORD, self.save)
        self.members[0]["role"] = "admin"
        with self.assertRaises(SystemExit):
            bootstrap.bootstrap(ADOPT, PASSWORD, self.save)
        self.assertEqual([p for p, b in self.calls if b], ["sign-in/email"] * 3)
        self.save.assert_not_called()

    def test_adopt_reuses_pending_invite_and_stops_after_uncertain_save(self):
        self.settings["setup"] = False
        self.invites.append(dict(email=ADMIN, organizationId="org1", role="admin",
                                 status="pending", expiresAt="2999-01-01T00:00:00Z"))
        self.save.side_effect = RuntimeError("exp_test " + PASSWORD)
        for _ in range(2):
            with self.assertRaises(SystemExit) as failure:
                bootstrap.bootstrap(ADOPT, PASSWORD, self.save)
            self.assertNotIn("exp_test", str(failure.exception))
            self.assertNotIn(PASSWORD, str(failure.exception))
        self.assertEqual([p for p, b in self.calls if b],
                         ["sign-in/email", "api-key/create", "sign-in/email"])
        self.save.assert_called_once_with("org1", "exp_test")

    def test_unscoped_key_not_saved(self):
        route = self.route
        self.route = lambda p, b: dict(route(p, b), metadata=None) if p == "api-key/create" else route(p, b)
        with self.assertRaises(SystemExit):
            bootstrap.bootstrap(FRESH, PASSWORD, self.save)
        self.assertEqual(len(self.keys), 1)
        self.save.assert_not_called()
