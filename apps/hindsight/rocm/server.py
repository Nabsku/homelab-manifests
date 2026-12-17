"""Private Hindsight TEI subset. Return logits: recall applies its own sigmoid."""
import json
import logging
import os
from pathlib import Path

MODEL = 'hindsight-ai/hs-rerank-1'
BATCH = 16
MAX_PAIRS = 150


def load():
    import torch

    if not torch.version.hip or not torch.cuda.is_available():
        raise RuntimeError('ROCm unavailable; leave reranking to the CPU member')
    return load_model('cuda', torch.float16)


def load_model(device, dtype):
    import torch
    from transformers import AutoModelForSequenceClassification, AutoTokenizer

    path = Path(os.environ.get('MODEL_PATH', '/model'))
    # The model volume contains tokenizer.json but not tokenizer_config.json.
    tokenizer = AutoTokenizer.from_pretrained(path, local_files_only=True, pad_token='<pad>')
    if tokenizer.pad_token_id != 0:
        raise ValueError('Unexpected padding token for hs-rerank-1')
    model = AutoModelForSequenceClassification.from_pretrained(
        path, local_files_only=True, use_safetensors=True,
        attn_implementation='sdpa',
    ).eval().to(device, dtype=dtype)

    @torch.inference_mode()
    def score(query, texts):
        tokens = tokenizer([query] * len(texts), texts, truncation=False)
        lengths = [len(row) for row in tokens.input_ids]
        # Do not silently truncate or exhaust shared memory on long contexts.
        if max(lengths) > model.config.max_position_embeddings:
            raise ValueError('input exceeds model context')
        order = sorted(range(len(texts)), key=lengths.__getitem__)
        scores = [None] * len(texts)
        while order:
            # Keep padded tokens within the measured batch envelope (16 x 155).
            size = min(BATCH, len(order))
            while size > 1 and size * lengths[order[size - 1]] > BATCH * 155:
                size -= 1
            batch, order = order[:size], order[size:]
            inputs = tokenizer.pad([
                {key: values[i] for key, values in tokens.items()} for i in batch
            ], padding=True, return_tensors='pt').to(device)
            logits = model(**inputs).logits.flatten().float().cpu()
            if not torch.isfinite(logits).all():
                raise ArithmeticError('non-finite scores')
            for i, value in zip(batch, logits.tolist(), strict=True):
                scores[i] = value
        return scores

    score('startup', ['health check'])
    return score


def application(score):
    def handle(env, respond):
        def reply(status, value):
            data = json.dumps(value, allow_nan=False).encode()
            respond(status, [('Content-Type', 'application/json'),
                             ('Content-Length', str(len(data)))])
            return [data]

        route = env['REQUEST_METHOD'], env['PATH_INFO']
        if route == ('GET', '/info'):
            return reply('200 OK', {'model_id': MODEL})
        if route != ('POST', '/rerank'):
            return reply('404 Not Found', {})
        try:
            body = json.load(env['wsgi.input'])
            query, texts = body['query'], body['texts']
            if not (isinstance(query, str) and isinstance(texts, list)
                    and 0 < len(texts) <= MAX_PAIRS and all(isinstance(t, str) for t in texts)):
                raise ValueError
        except (ValueError, KeyError, TypeError, RecursionError):
            return reply('400 Bad Request', {'error': 'expected query and 1-150 texts'})
        try:
            scores = score(query, texts)
            if len(scores) != len(texts):
                raise ArithmeticError
            return reply('200 OK', [{'index': i, 'score': scores[i]}
                                    for i in sorted(range(len(scores)), key=scores.__getitem__, reverse=True)])
        except Exception as error:
            logging.error('Scoring failed: %s', type(error).__name__)
            return reply('503 Service Unavailable', {'error': 'use fallback'})
    return handle


if __name__ == '__main__':
    from waitress import serve
    serve(application(load()), host='0.0.0.0', port=8080, threads=1,
          max_request_body_size=4194304, expose_tracebacks=False)
