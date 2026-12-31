import asyncio
import json
import math
import os
import secrets
import statistics
import subprocess
import sys
import time
from datetime import datetime
from urllib.parse import urlsplit

from corpus import corpus

BANK = "synthetic"
DB = "HINDSIGHT_API_DATABASE_URL"


def rank(ids: list[str], key: str) -> int:
    return ids.index(key) + 1 if key in ids else 0


def summarize(ranks: list[int]) -> dict[str, float]:
    return {
        "hit_at_1": statistics.mean(r == 1 for r in ranks),
        "hit_at_5": statistics.mean(0 < r <= 5 for r in ranks),
        "mrr_at_5": statistics.mean(1 / r if 0 < r <= 5 else 0 for r in ranks),
    }


async def measure(model: str) -> None:
    import asyncpg
    from hindsight_api import MemoryEngine
    from hindsight_api.engine.response_models import Budget
    from hindsight_api.models import RequestContext

    uri = os.environ[DB]
    engine = MemoryEngine(db_url=uri)
    ctx = RequestContext()
    await engine.initialize()
    conn = await asyncpg.connect(uri)
    try:
        items, cases = corpus()
        if model == "seed":
            for offset in range(0, len(items), 32):
                batch = [dict(content=item["content"], document_id=item["document_id"],
                              event_date=datetime.fromisoformat(item["timestamp"]))
                         for item in items[offset:offset + 32]]
                await engine.retain_batch_async(bank_id=BANK, contents=batch, request_context=ctx)
                print(f"Seeded {offset + len(batch)}/{len(items)}")
        dim = 384 if model == "seed" else 768
        rows = await conn.fetch(
            "SELECT document_id, vector_dims(embedding) AS width FROM memory_units WHERE bank_id=$1", BANK
        )
        expected = sorted(i["document_id"] for i in items)
        if sorted(r["document_id"] for r in rows) != expected or any(r["width"] != dim for r in rows):
            raise ValueError(f"Unexpected documents or dimensions: {model}")
        if model == "seed":
            return

        async def recall(request: dict) -> list[str]:
            response = await engine.recall_async(
                bank_id=BANK, query=request["query"], budget=Budget(request["budget"]),
                max_tokens=request["max_tokens"], question_date=datetime.fromisoformat(request["query_timestamp"]),
                request_context=ctx,
                reranking="cross_encoder",
            )
            return [fact.document_id for fact in response.results]

        await engine.retain_batch_async(
            bank_id="canary", contents=[dict(content="The canary lamp is amber.", document_id="lamp")],
            request_context=ctx,
        )
        canary = await engine.recall_async(
            bank_id="canary", query="What color is the canary lamp?", budget=Budget("mid"),
            max_tokens=256, request_context=ctx,
        )
        if not any(fact.document_id == "lamp" for fact in canary.results):
            raise ValueError("Post-swap write and recall failed")
        print("Verified post-swap write and recall with migration guard active")

        dense, final, timings, embedding_ms = [], [], [], []
        contrast_wins = 0
        groups = {}
        await recall(cases[0]["request"])
        for case in cases:
            request = case["request"]
            started = time.monotonic()
            vector, = await engine.embeddings.encode_query([request["query"]])
            embedding_ms.append(1000 * (time.monotonic() - started))
            if len(vector) != dim or not math.isclose(math.hypot(*vector), 1.0, abs_tol=0.01):
                raise ValueError(f"Invalid query vector: {model}")
            # Keep the reference ranking exact instead of using the approximate vector index.
            ordered = await conn.fetch(
                "SELECT document_id FROM memory_units WHERE bank_id=$1 ORDER BY (embedding <=> $2::vector) + 0, document_id",
                BANK, json.dumps([float(x) for x in vector]),
            )
            target = case["expected"]
            dense.append(rank([row["document_id"] for row in ordered], target))
            ids = await recall(request)
            final.append(rank(ids, target))
            other = rank(ids, case["contrast"])
            contrast_wins += int(other > 0 and (not final[-1] or other < final[-1]))
            groups.setdefault(case["category"], []).append(final[-1])
            print(json.dumps(dict(profile=model, category=case["category"], target=target, dense=dense[-1],
                                  final=final[-1], contrast=other)))
        for case in reversed(cases[::4]):
            start = time.monotonic()
            await recall(case["request"])
            timings.append(1000 * (time.monotonic() - start))
        if not all(dense):
            raise ValueError(f"Incomplete reference ranking: {model}")
        if not any(final):
            raise ValueError(f"No matching recall results: {model}")
        print(json.dumps(dict(profile=model, documents=len(items), queries=len(cases),
                              contrast_wins=contrast_wins, dense=summarize(dense), final=summarize(final),
                              categories={key: summarize(values) for key, values in groups.items()},
                              embedding_median_ms=statistics.median(embedding_ms),
                              embedding_p95_ms=sorted(embedding_ms)[math.ceil(len(embedding_ms) * 0.95) - 1],
                              samples=len(timings), median_ms=statistics.median(timings),
                              p95_ms=sorted(timings)[math.ceil(len(timings) * 0.95) - 1])))
    finally:
        await conn.close()
        await engine.close()


def run() -> None:
    from pg0 import Pg0

    pg = Pg0(name="recall", database="seed", username="benchmark", password=secrets.token_hex(24))
    uri = pg.start().uri
    try:
        address = urlsplit(uri)
        if address.hostname not in ("localhost", "127.0.0.1", "::1") or address.path != "/seed":
            raise ValueError("Expected disposable PostgreSQL")
        probe = [sys.executable, "-Bu", __file__]
        admin = ["hindsight-admin", "reembed", "--schema", "public"]
        env = dict(os.environ, HINDSIGHT_API_DATABASE_URL=uri)
        subprocess.run([*probe, "seed"], env=env, check=True)

        env.update(
            HINDSIGHT_API_EMBEDDINGS_PROVIDER="openai",
            HINDSIGHT_API_EMBEDDINGS_OPENAI_BASE_URL="http://127.0.0.1:18081/v1",
            HINDSIGHT_API_EMBEDDINGS_OPENAI_API_KEY=secrets.token_hex(16),
            HINDSIGHT_API_EMBEDDINGS_OPENAI_MODEL="embeddinggemma-2-q8-768-v1",
            HINDSIGHT_API_EMBEDDINGS_OPENAI_BATCH_SIZE="4",
            HINDSIGHT_API_EMBEDDINGS_QUERY_PREFIX="task: search result | query: ",
            HINDSIGHT_API_EMBEDDINGS_PASSAGE_PREFIX="title: none | text: ",
        )
        subprocess.run([*admin, "--batch-size", "4", "--concurrency", "1"], env=env, check=True)
        subprocess.run([*probe, "gateway"], env=env, check=True)
        subprocess.run([*admin, "--finish"], env=env, check=True)
    finally:
        pg.stop()


if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "run":
        run()
    elif mode in ("seed", "gateway"):
        asyncio.run(measure(mode))
    else:
        raise ValueError(mode)
