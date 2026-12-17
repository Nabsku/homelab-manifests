FROM ghcr.io/astral-sh/uv:0.13.17@sha256:8378047194bd6f361220fb1a9af9cebb3f348ae967f2c7d5997d47fc3dd64fe9 AS uv
FROM docker.io/library/python:3.12-slim@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016 AS build
WORKDIR /build
COPY pyproject.toml uv.lock ./
ENV UV_PYTHON_DOWNLOADS=never UV_NO_CACHE=1
RUN --mount=from=uv,source=/uv,target=/usr/local/bin/uv uv export --locked --no-dev --no-emit-project -o requirements.txt && \
    uv pip install --only-binary :all: --require-hashes --target /payload -r requirements.txt && \
    test ! -e /payload/torch
COPY server.py /payload/

FROM build AS inference-test
RUN --mount=from=uv,source=/uv,target=/usr/local/bin/uv uv sync --locked --only-group inference-test --no-install-project --no-build
ENV PYTHONPATH=/payload HF_HUB_OFFLINE=1 OMP_NUM_THREADS=2
USER 10001:10001
ENTRYPOINT ["/build/.venv/bin/python", "-B", "-"]

FROM build AS runtime
USER 10001:10001
ENTRYPOINT ["cp", "-R", "/payload/.", "/work/"]
