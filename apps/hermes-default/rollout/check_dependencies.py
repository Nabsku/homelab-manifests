"""Run only in the disposable CI container."""

import runpy
from pathlib import Path

from hermes_cli.config_backend import read_config_doc
from pm.environments import runtime_facts_path, selected_venv
from pm.paths import repo_root
from pm.recovery import refresh_dependencies
from tools.tool_backend_helpers import read_selection

home = Path.home()
config = home / "config.yaml"
with config.open("x") as stream:
    stream.write("stt: {language: de, use_gateway: true}")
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
# An image upgrade left PM with no selected environment.
root = repo_root()
facts = runtime_facts_path(root)
if not facts.is_relative_to(home):
    raise RuntimeError("PM state outside disposable home")
facts.parent.mkdir(parents=True, exist_ok=True)
with facts.open("x") as stream:
    stream.write('{"schema":1,"packages":{}}')
runpy.run_path("/etc/hermes/dependencies.py")
assert read_selection("stt") == "openai"
assert read_config_doc(config)["stt"]["language"] == "de"
generation = selected_venv(root)
assert generation.is_relative_to(home)
assert refresh_dependencies(root) == "current"  # Stage2 must not discard the generation.
mtime = config.stat().st_mtime_ns
runpy.run_path("/etc/hermes/dependencies.py")
assert selected_venv(root) == generation and config.stat().st_mtime_ns == mtime
