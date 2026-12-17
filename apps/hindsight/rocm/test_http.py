"""Exercise the packaged HTTP adapter without a GPU or model download."""
import http.client
import json
import threading
import unittest

import safetensors
import tokenizers
from waitress import create_server

import server


class Contract(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        def score(query, texts):
            if query == 'fail':
                raise RuntimeError('private text')
            return [float(text) for text in texts]

        cls.http = create_server(server.application(score), host='127.0.0.1', port=0, threads=1)
        cls.worker = threading.Thread(target=cls.http.run, daemon=True)
        cls.worker.start()

    @classmethod
    def tearDownClass(cls):
        cls.http.close()

    def request(self, path, body=None):
        client = http.client.HTTPConnection('127.0.0.1', self.http.effective_port, timeout=5)
        try:
            if body is None:
                client.request('GET', path)
            else:
                client.request('POST', path, json.dumps(body), {'Content-Type': 'application/json'})
            response = client.getresponse()
            return response.status, json.loads(response.read())
        finally:
            client.close()

    def test_info(self):
        self.assertEqual(self.request('/info'), (200, {'model_id': 'hindsight-ai/hs-rerank-1'}))

    def test_raw_scores_and_original_positions(self):
        body = {'query': 'example', 'texts': ['-4', '3', '3'], 'return_text': False}
        self.assertEqual(self.request('/rerank', body), (200, [
            {'index': 1, 'score': 3}, {'index': 2, 'score': 3}, {'index': 0, 'score': -4}]))

    def test_batch_boundary(self):
        for size, expected in [(0, 400), (150, 200), (151, 400)]:
            with self.subTest(size=size):
                status, _ = self.request('/rerank', {'query': 'q', 'texts': ['1'] * size})
                self.assertEqual(status, expected)

    def test_failure_does_not_expose_input_or_return_partial_scores(self):
        self.assertEqual(self.request('/rerank', {'query': 'fail', 'texts': ['private text']}),
                         (503, {'error': 'use fallback'}))


if __name__ == '__main__':
    unittest.main()
