"""Exercise the prepared module without installing plugins or starting a gateway."""

import asyncio
import importlib.util
import sys
from pathlib import Path
from unittest.mock import Mock, patch

spec = importlib.util.spec_from_file_location("gateway.recovery_trial", Path(sys.argv[1]) / "run_platform_reconcile.py")
module = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = module
spec.loader.exec_module(module)


async def check_recovery():
    assert module._RECOVERY_HEAD_START_SECS == 0
    for installed in (False, True):
        pending = asyncio.get_running_loop().create_future()
        with patch.object(module, "_recover_beside_start", return_value=pending) as spawn:
            assert await module.recover_plugins_for_start(skip=True) == (False, None)
            spawn.assert_not_called()
            assert await asyncio.wait_for(module.recover_plugins_for_start(), 1) == (False, pending)
            spawn.assert_called_once_with()
            runner = Mock()
            module.start_recovered_platforms(runner, pending)
            pending.set_result(installed)
            await asyncio.sleep(0)
            if installed:
                runner._schedule_platform_reconcile.assert_called_once_with(None, "plugin-installed")
            else:
                runner._schedule_platform_reconcile.assert_not_called()
            assert await module.recover_plugins_for_start() == (installed, None)


asyncio.run(check_recovery())

# Exercise the retained gateway sync against a disposable bundle and home.
from tools import skills_sync

home = Path(sys.argv[1])
assert skills_sync._skills_dir() == home / "skills"
bundle = home / "bundle"
source = bundle / "trial" / "SKILL.md"
source.parent.mkdir(parents=True)
installed = home / "skills/trial/SKILL.md"
with patch.object(skills_sync, "_get_bundled_dir", return_value=bundle):
    for version in ("one", "two"):
        source.write_text(f"---\nname: trial\ndescription: trial\n---\n{version}\n")
        skills_sync.sync_skills(quiet=True)
        assert installed.read_bytes() == source.read_bytes()
    installed.write_text("local edit")
    source.write_text(source.read_text().replace("two", "three"))
    skills_sync.sync_skills(quiet=True)
    assert installed.read_text() == "local edit"
