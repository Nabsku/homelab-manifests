"""Reject missing managed policy before Hermes can fall back to local settings."""

from pathlib import Path

from hermes_cli.env_loader import selected_config_backend_name
from hermes_cli.managed_scope import load_managed_config

if selected_config_backend_name(Path.home()) != "file":
    raise SystemExit("Managed configuration requires the file backend")

executor = load_managed_config(strict=True)["mcp_servers"]["executor"]
if executor["tools"]["include"] != ["search", "describe", "skills", "execute"]:
    raise SystemExit("Invalid Executor tool policy")
if executor["elicitation"]["enabled"] is not True or executor["sampling"]["enabled"] is not False:
    raise SystemExit("Invalid Executor interaction policy")
