from pathlib import Path
from statistics import median
from time import perf_counter, sleep

import torch

print('PyTorch', torch.__version__, 'HIP', torch.version.hip, list(Path('/dev/dri').glob('renderD*')))
if not torch.version.hip or torch.cuda.device_count() != 1 or not Path('/dev/kfd').is_char_device():
    raise RuntimeError('Expected one ROCm GPU and KFD')
device = torch.cuda.get_device_properties(0)
print(device.name, device.gcnArchName, 'free_total_bytes', torch.cuda.mem_get_info())
torch.manual_seed(42)
x = torch.randint(-2, 3, (32, 256)).float()
w = torch.randint(-1, 2, (256, 256)).float() / 16
v = torch.randint(-1, 2, (256, 16)).float() / 16
expected = (x @ w).relu() @ v
with torch.inference_mode():
    for dtype in (torch.float32, torch.float16):
        data, first, second = [t.to('cuda', dtype) for t in (x, w, v)]
        elapsed = []
        for _ in range(301):
            sleep(0.05)
            start = perf_counter()
            result = (data @ first).relu() @ second
            torch.cuda.synchronize()
            elapsed.append((perf_counter() - start) * 1000)
            if not result.is_cuda:
                raise RuntimeError('Unexpected CPU output')
            torch.testing.assert_close(result.cpu().float(), expected, atol=0.01, rtol=0.01)
        print(dtype, 'median_ms', median(elapsed[1:]))
