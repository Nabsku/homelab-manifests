root = Path(sys.argv[1])
digest = os.environ["IMAGE_DIGEST"]
cache = root / ("v1-" + digest)
assert not (cache / "opt/hermes/plugins").exists()
marker = cache / "reuse"
marker.touch()
warm(root, digest)
assert marker.exists()
result = subprocess.run(
    [sys.executable, "-Bv", "-c", "import gateway.run"],
    env={**os.environ, "PYTHONPYCACHEPREFIX": str(cache)}, capture_output=True, check=True,
)
assert f"code object from '{cache}/opt/hermes/gateway/run." in result.stderr.decode()
warm(root, "0" * 64)
assert not cache.exists()
