"""Exercise the installed PM in a disposable home, never the gateway profile."""

import os
import runpy
from pathlib import Path
from unittest.mock import patch

from hermes_cli.config_backend import read_config_doc
from pm.environments import runtime_facts_path, selected_venv
from pm.paths import repo_root
from pm.recovery import refresh_dependencies

home = Path(os.environ["HERMES_HOME"])
config = home / "config.yaml"
assert read_config_doc(config) == {"stt": {"provider": "openai"}}
plugin = home / "plugins/hindsight"
plugin.mkdir(parents=True)
(plugin / "plugin.yaml").write_text("name: hindsight\nversion: 2.0.0\n")
project = plugin / "pyproject.toml"
project.write_text('''[project]
name = "hermes-plugin-hindsight"
version = "2.0.0"
dependencies = ["hindsight-client>=0.10.1,<2", "hindsight-embed>=0.10.3,<2"]
[tool.uv]
package = false
''')
ensure = runpy.run_path(os.environ.get("PROBE_SCRIPT", "/etc/hermes/dependencies.py"))["ensure"]
root = repo_root()
facts = runtime_facts_path(root)
assert facts.is_relative_to(home) and not facts.exists()
with patch("pm.client.sync_venv", side_effect=RuntimeError("offline")) as sync:
    try:
        ensure()
    except RuntimeError as err:
        assert str(err) == "offline"
    else:
        raise AssertionError("missing dependency generation accepted")
    sync.assert_called_once_with(explicit=True)
assert read_config_doc(config) == {"stt": {"provider": "openai"}, "memory": {"provider": "hindsight"}}
mtime = config.stat().st_mtime_ns
# Reproduce an upgrade after PM has dropped the old selection in favor of the image.
facts.parent.mkdir(parents=True, exist_ok=True)
facts.write_text('{"schema":1,"packages":{}}')
ensure()
generation = selected_venv(root)
assert generation.is_relative_to(home)
with patch("pm.client.sync_venv", side_effect=AssertionError("unexpected warm rebuild")):
    assert refresh_dependencies(root) == "current"  # upstream stage2
    ensure()
    assert selected_venv(root) == generation and config.stat().st_mtime_ns == mtime
