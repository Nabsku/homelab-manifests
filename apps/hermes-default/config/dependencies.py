"""Include the managed memory plugin in the image upgrade dependency selection."""

import os
import subprocess
import tomllib
from pathlib import Path

from hermes_cli.managed_scope import load_managed_config
from pm import client, install
from pm.environments import selected_venv, venv_command
from pm.paths import repo_root
from pm.plugin_declarations import read_python_declaration
from pm.plugin_inputs import Candidates
from pm.recovery import _baseline_gaps, _rebuild_shortfall

REQUIREMENTS = ("hindsight-client>=0.10.1,<2", "hindsight-embed>=0.10.3,<2")
PROBE = """
import sys
from importlib.metadata import version
from packaging.requirements import Requirement

for spec in sys.argv[1:]:
    req = Requirement(spec)
    if version(req.name) not in req.specifier:
        raise SystemExit(f"Incompatible dependency: {spec}")
import hindsight_client, hindsight_embed
"""


def ensure():
    policy = load_managed_config(strict=True)
    if (policy["memory"]["provider"] != "hindsight" or policy["plugins"]["enabled"] != ["hindsight"]
            or "hindsight" in policy["plugins"]["disabled"]):
        raise ValueError("Review the managed plugin selection")
    plugin = Path(os.environ["HERMES_HOME"]) / "plugins/hindsight"
    if plugin.resolve(strict=True) != plugin or any((plugin / name).is_symlink() for name in ("plugin.yaml", "pyproject.toml")):
        raise ValueError("Unsafe Hindsight plugin path")
    with (plugin / "pyproject.toml").open("rb") as stream:
        project = tomllib.load(stream)
    if (project["project"]["name"] != "hermes-plugin-hindsight" or project["tool"]["uv"] != {"package": False}
            or "build-system" in project):
        raise ValueError("Expected a dependency-only Hindsight plugin")
    declaration = read_python_declaration(plugin)
    if declaration.manifest["name"] != "hindsight" or declaration.install_requirements != REQUIREMENTS:
        raise ValueError("Review the Hindsight plugin dependencies")

    # PM discovers local profiles, not /etc/hermes. Add to that union without editing profiles.
    root = repo_root()
    plugins = Candidates([plugin])
    missing = _baseline_gaps(root)
    if missing or not install.venv_is_current(plugins=plugins):
        if reason := _rebuild_shortfall():
            raise RuntimeError(reason)
        client.sync_venv(missing or None, plugins=plugins, explicit=True, automatic=missing)
        if not install.venv_is_current(plugins=plugins):
            raise RuntimeError("PM did not select the managed plugin environment")
    python = venv_command(root, selected_venv(root), ("-I", "-B"))
    subprocess.run([*python, "-c", PROBE, *REQUIREMENTS], check=True, timeout=30)
    print("Managed Hindsight dependencies verified")


if __name__ == "__main__":
    ensure()
