import subprocess
from pathlib import Path
from hermes_cli.config_backend import read_config_doc, write_config_keys
from hermes_cli.managed_scope import load_managed_config
from pm import client, environments, recovery

root, config = Path("/opt/hermes"), Path.home() / "config.yaml"
# Hermes reads these selectors from the raw profile, before managed overrides.
managed = load_managed_config(strict=True)
local = read_config_doc(config)
updates = {}
for section, key in (("memory", "provider"), ("stt", "provider"), ("stt", "use_gateway")):
    value = managed[section][key]
    if (local.get(section) or {}).get(key) != value:
        updates[f"{section}.{key}"] = value
if updates:
    write_config_keys(config, updates)
if recovery.refresh_dependencies(root) == "base":
    client.sync_venv(explicit=True)
python = environments.venv_command(root, environments.selected_venv(root), ("-I", "-B"))
subprocess.run([*python, "-c", "import hindsight_client, hindsight_embed"], check=True, timeout=30)
