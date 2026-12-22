"""Reject missing managed policy before Hermes can fall back to local settings."""

from pathlib import Path

from hermes_cli.env_loader import selected_config_backend_name
from hermes_cli.managed_scope import load_managed_config

if selected_config_backend_name(Path.home()) != "file":
    raise SystemExit("Managed configuration requires the file backend")

managed = load_managed_config(strict=True)
stt = managed["stt"]
if stt["enabled"] is not True or stt["provider"] != "inference":
    raise SystemExit("Invalid transcription policy")
inference = stt["providers"]["inference"]
if inference["type"] != "command" or not inference["command"].strip():
    raise SystemExit("Missing inference command")

executor = managed["mcp_servers"]["executor"]
if executor["tools"]["include"] != ["search", "describe", "skills", "execute"]:
    raise SystemExit("Invalid Executor tool policy")
if executor["elicitation"]["enabled"] is not True or executor["sampling"]["enabled"] is not False:
    raise SystemExit("Invalid Executor interaction policy")
