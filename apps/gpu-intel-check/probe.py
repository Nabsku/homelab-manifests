from pathlib import Path
from statistics import median
from time import perf_counter, sleep

import numpy as np
import openvino as ov
from openvino import opset13 as ops

core = ov.Core()
print('OpenVINO', ov.__version__, core.available_devices, list(Path('/dev/dri').glob('renderD*')))
if len([d for d in core.available_devices if d.split('.')[0] == 'GPU']) != 1:
    raise RuntimeError('Expected one Intel GPU')
for key in ('FULL_DEVICE_NAME', 'OPTIMIZATION_CAPABILITIES', 'GPU_DEVICE_TOTAL_MEM_SIZE'):
    if key in core.get_property('GPU', 'SUPPORTED_PROPERTIES'):
        print(key, core.get_property('GPU', key))

rng = np.random.default_rng(42)
x = rng.integers(-2, 3, (32, 256)).astype(np.float32)
w = rng.integers(-1, 2, (256, 256)).astype(np.float32) / 16
v = rng.integers(-1, 2, (256, 16)).astype(np.float32) / 16
expected = np.maximum(x @ w, 0) @ v
for dtype, precision in ((np.float32, ov.Type.f32), (np.float16, ov.Type.f16)):
    data = ops.parameter(x.shape, dtype=dtype)
    hidden = ops.relu(ops.matmul(data, ops.constant(w.astype(dtype)), False, False))
    out = ops.matmul(hidden, ops.constant(v.astype(dtype)), False, False)
    model = ov.Model([out], [data])
    compiled = core.compile_model(model, 'GPU', {'INFERENCE_PRECISION_HINT': precision})
    devices = compiled.get_property('EXECUTION_DEVICES')
    if not devices or not all(d.split('.')[0] == 'GPU' for d in devices):
        raise RuntimeError(devices)
    inputs = [x.astype(dtype)]
    elapsed = []
    for _ in range(301):
        sleep(0.05)
        start = perf_counter()
        result = compiled(inputs)[0]
        elapsed.append((perf_counter() - start) * 1000)
        np.testing.assert_allclose(result, expected, atol=0.01, rtol=0.01, equal_nan=False)
    print(devices, precision, 'median_ms', median(elapsed[1:]))
