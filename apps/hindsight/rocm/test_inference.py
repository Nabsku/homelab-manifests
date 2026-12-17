"""Run the production loader with CPU torch and the pinned model, offline."""
import math
import unittest

import torch

import server


class Inference(unittest.TestCase):
    def test_requires_rocm_in_production(self):
        with self.assertRaisesRegex(RuntimeError, 'ROCm unavailable'):
            server.load()

    def test_model_scores_in_input_order(self):
        score = server.load_model('cpu', torch.float32)
        query = 'What is the capital of France?'
        texts = ['A cake recipe.', 'Paris is the capital of France.', 'A cake recipe.']
        scores = score(query, texts)
        self.assertEqual(len(scores), len(texts))
        self.assertTrue(all(map(math.isfinite, scores)))
        self.assertGreater(scores[1], scores[0])
        self.assertLess(scores[0], 0)  # Return logits, not probabilities.
        self.assertAlmostEqual(scores[0], scores[2], places=4)


if __name__ == '__main__':
    unittest.main()
