import subprocess
from pathlib import Path
from hermes_cli.config_backend import read_config_doc, write_config_key
from hermes_cli.managed_scope import load_managed_config
from pm import client, environments, recovery

root, config = Path("/opt/hermes"), Path.home() / "config.yaml"
provider = load_managed_config(strict=True)["memory"]["provider"]
if (read_config_doc(config).get("memory") or {}).get("provider") != provider:
    write_config_key(config, "memory.provider", provider)
if recovery.refresh_dependencies(root) == "base":
    client.sync_venv(explicit=True)
python = environments.venv_command(root, environments.selected_venv(root), ("-I", "-B"))
subprocess.run([*python, "-c", "import hindsight_client, hindsight_embed"], check=True, timeout=30)
