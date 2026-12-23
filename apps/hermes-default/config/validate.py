"""Reject missing managed policy before Hermes can fall back to local settings."""

from pathlib import Path

from hermes_cli.env_loader import selected_config_backend_name
from hermes_cli.managed_scope import load_managed_config
from tools.tool_backend_helpers import read_selection

if selected_config_backend_name(Path.home()) != "file":
    raise SystemExit("Managed configuration requires the file backend")

managed = load_managed_config(strict=True)
sessions = managed["sessions"]
if (sessions["auto_prune"] is not True or sessions["retention_days"] != 90
        or sessions["min_interval_hours"] != 24 or sessions["vacuum_after_prune"] is not False):
    raise SystemExit("Invalid session retention policy")

executor = managed["mcp_servers"]["executor"]
if executor["tools"]["include"] != ["search", "describe", "skills", "execute"]:
    raise SystemExit("Invalid Executor tool policy")
if executor["elicitation"]["enabled"] is not True or executor["sampling"]["enabled"] is not False:
    raise SystemExit("Invalid Executor interaction policy")

# Hermes checks the raw profile selection before it resolves the managed endpoint.
if read_selection("stt") != "openai":
    raise SystemExit("Invalid transcription selection")
stt = managed["stt"]
if stt["enabled"] is not True or stt["provider"] != "openai" or stt["use_gateway"] is not False:
    raise SystemExit("Invalid transcription policy")
if stt["openai"]["base_url"] != "http://127.0.0.1:18081/v1" or stt["openai"]["api_key"] != "":
    raise SystemExit("Transcription requires the local inference listener")
