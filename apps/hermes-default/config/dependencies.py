"""Include the managed memory plugin in the image upgrade dependency selection."""

import os
import subprocess
import tomllib
from pathlib import Path

from hermes_cli.config_backend import read_config_doc, write_config_key
from hermes_cli.managed_scope import load_managed_config
from pm import client, install
from pm.environments import selected_venv, venv_command
from pm.paths import repo_root
from pm.plugin_declarations import read_python_declaration
from pm.plugins_state import enabled_plugins_ordered
from pm.recovery import refresh_dependencies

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

    # PM reads the local file, not the managed layer. Mirror only the selector.
    config = plugin.parent.parent / "config.yaml"
    if config.is_symlink():
        raise ValueError("Refusing a linked profile configuration")
    provider = policy["memory"]["provider"]
    if (read_config_doc(config).get("memory") or {}).get("provider") != provider:
        write_config_key(config, "memory.provider", provider)
    if provider not in enabled_plugins_ordered().get(plugin.parent, ()):
        raise RuntimeError("Local plugin selection excludes managed Hindsight")

    root = repo_root()
    result = refresh_dependencies(root)
    print("dependency refresh", result, flush=True)
    # Native refresh skips homes with no recorded dependency generation.
    if result == "base":
        client.sync_venv(explicit=True)
    if result == "fallback" or not install.venv_is_current():
        raise RuntimeError("Hindsight dependency environment is not current")
    python = venv_command(root, selected_venv(root), ("-I", "-B"))
    subprocess.run([*python, "-c", PROBE, *REQUIREMENTS], check=True, timeout=30)
    print("Managed Hindsight dependencies verified")


if __name__ == "__main__":
    ensure()
