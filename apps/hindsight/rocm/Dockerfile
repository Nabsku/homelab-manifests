FROM docker.io/library/python:3.12-slim@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016
# The ROCm runtime supplies torch, numpy, packaging, pyyaml, filelock and fsspec.
COPY requirements.txt /build/
RUN python -m pip install --disable-pip-version-check --no-cache-dir --no-compile --no-deps --only-binary=:all: --require-hashes --target=/payload -r /build/requirements.txt
COPY server.py /payload/
USER 10001:10001
ENTRYPOINT ["cp", "-R", "/payload/.", "/work/"]
