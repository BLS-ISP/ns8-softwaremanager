# ==============================================================================
# Stage 1: Build Vue 3 Admin Web Console & Software Center Desktop UI Assets
# ==============================================================================
FROM docker.io/library/node:22-alpine AS web-builder

WORKDIR /web
COPY web/package*.json ./
RUN npm install
COPY web/ ./
RUN npm run build

WORKDIR /center-ui
COPY agent/crates/swm-center/ui/package*.json ./
RUN npm install
COPY agent/crates/swm-center/ui/ ./
RUN npm run build

# ==============================================================================
# Stage 2: Build Linux Rust Workspace Binaries (swm-agent & swm-center)
#   Copies /center-ui/dist BEFORE cargo build so swm-center embeds fresh UI!
# ==============================================================================
FROM docker.io/library/rust:1-trixie AS agent-builder

WORKDIR /src/agent
COPY agent/ ./
COPY prebuilt-agents/linux/ /prebuilt-linux/
RUN rm -rf /src/agent/crates/swm-center/ui/dist
COPY --from=web-builder /center-ui/dist /src/agent/crates/swm-center/ui/dist

RUN mkdir -p /out/linux /out/linux-amd64 /out/windows && \
    if [ -f /prebuilt-linux/swm-agent ] && [ -f /prebuilt-linux/swm-center ]; then \
        cp /prebuilt-linux/swm-agent /prebuilt-linux/swm-center /out/linux/ && \
        cp /prebuilt-linux/swm-agent /prebuilt-linux/swm-center /out/linux-amd64/ && \
        chmod 0755 /out/linux/swm-agent /out/linux/swm-center /out/linux-amd64/swm-agent /out/linux-amd64/swm-center; \
    else \
        cargo build --release --workspace && \
        cp target/release/swm-agent target/release/swm-center /out/linux/ && \
        cp target/release/swm-agent target/release/swm-center /out/linux-amd64/; \
    fi && \
    cp -r /src/agent/crates/swm-center/ui/dist /out/linux/swm-center-ui && \
    cp -r /src/agent/crates/swm-center/ui/dist /out/linux-amd64/swm-center-ui

# ==============================================================================
# Stage 3: Build Isolated Python Virtualenv (Debian 13 Trixie)
#   Excludes test-only pytest packages and strips pip/wheel from runtime venv.
# ==============================================================================
FROM docker.io/library/python:3.12-slim-trixie AS python-builder

COPY server/requirements.txt /tmp/requirements.txt
RUN python -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --upgrade pip && \
    grep -viE '^\s*pytest' /tmp/requirements.txt > /tmp/requirements-runtime.txt && \
    /opt/venv/bin/pip install --no-cache-dir -r /tmp/requirements-runtime.txt && \
    rm -rf /opt/venv/lib/python3.12/site-packages/pip* \
           /opt/venv/lib/python3.12/site-packages/wheel* \
           /opt/venv/lib/python3.12/site-packages/setuptools* \
           /opt/venv/bin/pip* \
           /tmp/requirements.txt /tmp/requirements-runtime.txt

# ==============================================================================
# Stage 4: Hardened FastAPI Management Server Runtime Image (Debian 13 Trixie)
# ==============================================================================
FROM docker.io/library/python:3.12-slim-trixie

LABEL org.opencontainers.image.source="https://github.com/BLS-ISP/ns8-softwaremanager" \
      org.opencontainers.image.description="FastAPI Server, Admin Web Console & Client Binaries for NS8-SoftwareManager (Debian 13 Trixie)" \
      org.opencontainers.image.vendor="BLS-ISP" \
      org.opencontainers.image.licenses="GPL-3.0-or-later"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:${PATH}" \
    DATA_DIR=/data \
    WEB_DIST_DIR=/app/web/dist \
    STATIC_AGENTS_DIR=/app/agents

RUN apt-get update && \
    apt-get upgrade -y --no-install-recommends && \
    apt-get autoremove -y && \
    rm -rf /var/lib/apt/lists/* \
           /usr/local/lib/python3.12/site-packages/pip* \
           /usr/local/lib/python3.12/site-packages/wheel* \
           /usr/local/lib/python3.12/site-packages/setuptools* \
           /usr/local/lib/python3.12/ensurepip \
           /usr/local/bin/pip*

WORKDIR /app/server

COPY --from=python-builder /opt/venv /opt/venv
COPY server/ /app/server/
COPY --from=web-builder /web/dist /app/web/dist
COPY --from=agent-builder /out/ /app/agents/
COPY prebuilt-agents/windows/ /app/agents/windows/
# Stage prebuilt-agents/macos-universal/ when present (keeps local builds without prebuilt macOS artifacts non-fatal)
COPY prebuilt-agents/ /tmp/prebuilt-agents/

RUN useradd --create-home --uid 1001 swm && \
    mkdir -p /data /app/agents/linux /app/agents/linux-amd64 /app/agents/windows \
             /app/agents/macos-universal /app/agents/macos /app/agents/macos-arm64 /app/agents/macos-amd64 && \
    if [ -d /tmp/prebuilt-agents/macos-universal ]; then \
        cp -a /tmp/prebuilt-agents/macos-universal/. /app/agents/macos-universal/ 2>/dev/null || true; \
    fi && \
    for bin in swm-agent swm-center; do \
        if [ -f "/app/agents/macos-universal/${bin}" ]; then \
            chmod 0755 "/app/agents/macos-universal/${bin}" && \
            cp "/app/agents/macos-universal/${bin}" "/app/agents/macos/${bin}" && \
            cp "/app/agents/macos-universal/${bin}" "/app/agents/macos-arm64/${bin}" && \
            cp "/app/agents/macos-universal/${bin}" "/app/agents/macos-amd64/${bin}" && \
            chmod 0755 "/app/agents/macos/${bin}" "/app/agents/macos-arm64/${bin}" "/app/agents/macos-amd64/${bin}"; \
        fi; \
    done && \
    rm -rf /tmp/prebuilt-agents && \
    chown -R swm:swm /app /data

USER swm
EXPOSE 8080

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080"]
