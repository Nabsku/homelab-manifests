"""Run in the offline image with a disposable profile, never a real PM install."""

import os
import runpy
import subprocess
from pathlib import Path
from unittest.mock import patch

from pm.plugin_inputs import Candidates

home = Path(os.environ["HERMES_HOME"])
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
with patch("pm.recovery._rebuild_shortfall", return_value=""):
    module = runpy.run_path(os.environ.get("PROBE_SCRIPT", "/etc/hermes/dependencies.py"))
ensure = module["ensure"]
with patch("pm.client.sync_venv", autospec=True, side_effect=RuntimeError("offline")) as sync:
    try:
        ensure()
    except RuntimeError as err:
        assert str(err) == "offline"
    else:
        raise AssertionError("managed-only plugin was ignored")
    sync.assert_called_once_with(None, plugins=Candidates([plugin]), explicit=True, automatic=[])
    sync.reset_mock()
    sync.side_effect = None
    with patch("pm.install.venv_is_current", side_effect=[False, True]), patch("subprocess.run") as probe:
        ensure()
        sync.assert_called_once()
        probe.assert_called_once()
    sync.reset_mock()
    with patch("pm.install.venv_is_current", return_value=True):
        # Even a matching stamp cannot mask missing packages.
        try:
            ensure()
        except subprocess.CalledProcessError:
            pass
        else:
            raise AssertionError("incomplete environment passed preflight")
        with patch("subprocess.run") as probe:
            ensure()
            probe.assert_called_once()
    project.write_text(project.read_text().replace("hindsight-client", "unexpected"))
    try:
        ensure()
    except ValueError:
        pass
    else:
        raise AssertionError("unexpected dependencies accepted")
    sync.assert_not_called()
