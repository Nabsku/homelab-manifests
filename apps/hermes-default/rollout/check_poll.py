"""Run the prepared adapter with the real PTB updater and an offline HTTP transport."""

import asyncio
import importlib.util
import sys
from pathlib import Path
from urllib.parse import parse_qs

import httpx
from telegram.ext import Application
from telegram.request import HTTPXRequest

sys.path.insert(0, "/opt/hermes")
spec = importlib.util.spec_from_file_location("plugins.platforms.telegram.trial", Path(sys.argv[1]) / "adapter.py")
module = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = module
spec.loader.exec_module(module)


async def check(case: str) -> None:
    adapter = module.TelegramAdapter(module.PlatformConfig())
    polls = []
    sent = asyncio.Event()
    release = asyncio.Event()
    second = asyncio.Event()

    async def respond(request):
        method = request.url.path.split("/")[-1]
        data = parse_qs(request.content.decode())
        if method == "getMe":
            result = {"id": 1, "first_name": "Test", "is_bot": True}
        elif method == "deleteWebhook":
            assert data["drop_pending_updates"] == ["false"]
            result = True
        else:
            assert method == "getUpdates"
            polls.append(data)
            result = []
            if len(polls) == 1:
                sent.set()
                await release.wait()
                if case == "error":
                    return httpx.Response(409, json={"ok": False, "description": "Conflict"})
                if case == "queued":
                    result = [{"update_id": 41}]
            else:
                second.set()
                await asyncio.sleep(0.02)
        return httpx.Response(200, json={"ok": True, "result": result})

    def transport():
        return HTTPXRequest(httpx_kwargs={"transport": httpx.MockTransport(respond)})

    polling = adapter._instrument_polling_request(transport())
    app = Application.builder().token("offline").request(transport()).get_updates_request(polling).build()
    adapter._app = app
    async with app:
        start = asyncio.create_task(adapter._start_polling_resilient(
            drop_pending_updates=False, error_callback=None, require_progress=case != "reconnect"))
        try:
            await sent.wait()
            if case != "reconnect":
                assert not start.done()
            release.set()
            if case == "error":
                try:
                    await start
                except OSError:
                    assert not adapter._polling_progress_event.is_set()
                    return
                raise AssertionError("polling error passed readiness")
            assert await start
            await second.wait()
            assert polls[0]["timeout"] == (["10"] if case == "reconnect" else ["0"]), polls[0]
            assert polls[0]["offset"] == ["0"]
            assert polls[1]["timeout"] == ["10"]
            assert polls[0]["allowed_updates"] == polls[1]["allowed_updates"]
            if case == "queued":
                assert app.update_queue.get_nowait().update_id == 41 and app.update_queue.empty()
                assert polls[1]["offset"] == ["42"]
        finally:
            release.set()
            if app.updater.running:
                await app.updater.stop()


for case in ("idle", "queued", "error", "reconnect"):
    asyncio.run(asyncio.wait_for(check(case), 10))
    print("Telegram polling:", case, "passed")
