"""Compare committed Infisical inputs without reading the working tree."""

import subprocess
import sys
import tomllib


def git(*args):
    return subprocess.check_output(["git", *args], text=True)


def opentofu(revision):
    return tomllib.loads(git("show", f"{revision}:mise.toml"))["tools"]["opentofu"]


reviewed, current = sys.argv[1:]
changed = git(
    "diff", "--name-only", "--no-renames", reviewed, current, "--",
    ":(top)terraform/infisical/",
    ":(top)terraform/zitadel/oidc-folders.json",
    ":(top).github/workflows/infisical.yml",
).splitlines()
if opentofu(reviewed) != opentofu(current):
    changed.append("mise.toml (tools.opentofu)")
if changed:
    sys.exit(f"Infisical inputs changed on main: {', '.join(changed)}. Run a fresh plan.")
