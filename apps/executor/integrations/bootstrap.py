"""One-shot self-host setup or explicit adoption (Executor 2.0.0-beta.97)."""
from datetime import datetime, timezone
import http.client
from http.cookies import SimpleCookie
import json
import re

from deploy import HOST, identifier, require


class Session:
    def __init__(self):
        self.cookies = SimpleCookie()

    def __call__(self, path, payload=None):
        headers = {"Origin": "https://" + HOST, "Content-Type": "application/json"}
        if self.cookies:
            headers["Cookie"] = "; ".join(f"{m.key}={m.coded_value}" for m in self.cookies.values())
        conn = http.client.HTTPSConnection(HOST, timeout=30)
        try:
            body = None if payload is None else json.dumps(payload).encode()
            conn.request("GET" if body is None else "POST", "/api/auth/" + path, body, headers)
            response = conn.getresponse()
            require(response.status == 200,
                    f"Executor {path.split('?')[0]}: HTTP {response.status}")
            for name, value in response.getheaders():
                if name.lower() == "set-cookie":
                    self.cookies.load(value)
            return json.load(response)
        finally:
            conn.close()


def bootstrap(config: dict, password: str, save: callable):
    """Require owner_email, admin_email, organization_name, plus fresh=True or
    adoption={organization_id, owner_user_id}. On adoption only, admin_only=True
    reconciles SSO membership without issuing or saving another token.
    """
    try:
        _bootstrap(Session(), config, password, save)
    except Exception:
        raise SystemExit("Executor bootstrap failed; inspect instance and token state before retry") from None


def _bootstrap(api, config, password, save):
    owner, admin = config["owner_email"].lower(), config["admin_email"].lower()
    name = config["organization_name"]
    require(owner != admin and all(re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", e)
                                   for e in (owner, admin)), "Distinct owner and admin emails required")
    require(isinstance(name, str) and name == name.strip() and 1 <= len(name) <= 100,
            "Invalid organization name")
    require(isinstance(password, str) and password.strip() and 8 <= len(password) <= 128,
            "Invalid automation password")
    fresh = config.get("fresh", False)
    admin_only = config.get("admin_only", False)
    require(type(fresh) is bool and type(admin_only) is bool, "Expected boolean opt-in")
    require(admin_only or callable(save), "Credential handoff required")
    if fresh:
        require("adoption" not in config and not admin_only, "Conflicting setup options")
    else:
        mapping = config.get("adoption")
        require(isinstance(mapping, dict) and set(mapping) == {"organization_id", "owner_user_id"},
                "Explicit adoption mapping required")
        identifier(mapping["organization_id"])
        identifier(mapping["owner_user_id"])

    settings = api("self-host/config")
    require(settings.get("setup") is fresh and settings.get("sso") is True,
            "Unexpected setup state or SSO unavailable; check adoption mapping")
    credentials = {"email": owner, "password": password}
    if fresh:
        result = api("self-host/setup", dict(credentials, name="Executor Automation", organizationName=name))
        require(result.get("status") is True, "Setup inconclusive; inspect before adoption")
    else:
        api("sign-in/email", credentials)

    session = api("get-session")
    user = session["user"]
    org, = api("organization/list")
    org_id = identifier(org["id"])
    require(user["email"].lower() == owner and org["name"] == name and
            session["session"]["activeOrganizationId"] == org_id, "Automation identity mismatch")
    if not fresh:
        require(org_id == mapping["organization_id"] and user["id"] == mapping["owner_user_id"],
                "Adoption mapping mismatch")
    members = api(f"organization/list-members?organizationId={org_id}&limit=100&offset=0")
    rows = members["members"]
    require(len(rows) == members["total"] and all(m["organizationId"] == org_id for m in rows),
            "Incomplete organization members")
    account, = [m for m in rows if m["user"]["email"].lower() == owner]
    require(account["userId"] == user["id"] and account["role"] == "owner",
            "Automation account must already own the organization")
    if not admin_only:
        keys = api("api-key/list?limit=100&offset=0")
        require(len(keys["apiKeys"]) == keys["total"] and
                not any(k["name"] == TOKEN_NAME for k in keys["apiKeys"]),
                "Check existing automation tokens before retry; use admin_only for role reconciliation")
    reconcile_admin(api, org_id, admin, rows)
    if not admin_only:
        scope = {"organization": org_id}
        key = api("api-key/create", {"name": TOKEN_NAME, "metadata": scope})
        require(key.get("metadata") == scope and key.get("enabled") is True and
                key["key"].startswith("exp_"), "Unexpected PAT; inspect and revoke before retry")
        try:
            save(org_id, key["key"])
        except (Exception, SystemExit):
            raise SystemExit("PAT handoff uncertain; inspect destination and tokens before retry") from None


TOKEN_NAME = "Executor reader (GitOps)"


def reconcile_admin(api, org_id, email, rows):
    # beta.97 auto-joins a verified SSO user as member, even with an admin invite.
    matches = [m for m in rows if m["user"]["email"].lower() == email]
    if matches:
        require(len(matches) == 1, "Ambiguous admin membership")
        member = matches[0]
        if member["role"] == "admin":
            return
        require(member["role"] == "member", "Refusing to change owner or unknown role")
        updated = api("organization/update-member-role", {
            "organizationId": org_id, "memberId": identifier(member["id"]), "role": "admin"})
        require(updated["role"] == "admin" and updated["organizationId"] == org_id and
                updated["userId"] == member["userId"] and updated["id"] == member["id"],
                "Admin promotion not confirmed")
        return

    invitations = api(f"organization/list-invitations?organizationId={org_id}")
    pending = [i for i in invitations if i["email"].lower() == email and i["status"] == "pending"]
    require(len(pending) <= 1, "Ambiguous admin invitation")
    if pending:
        invite = pending[0]
    else:
        invite = api("organization/invite-member", {"organizationId": org_id, "email": email,
                                                    "role": "admin"})
    require(invite["organizationId"] == org_id and invite["email"].lower() == email and
            invite["role"] == "admin" and invite["status"] == "pending" and
            datetime.fromisoformat(invite["expiresAt"].replace("Z", "+00:00")) > datetime.now(timezone.utc),
            "Conflicting or expired admin invitation; review before retry")
