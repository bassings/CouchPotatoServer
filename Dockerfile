# CouchPotato Docker Container
# Multi-stage build for smaller image
#
# Base image: python:3.15-alpine (Alpine Linux / musl), pinned by digest below.
# Alpine avoids the Debian OS packages that previously carried unfixed
# vulnerabilities. Re-scan every rebuilt image; the base alone is not the gate.

# Both stages require patched libc packages for CVE-2026-107891.
# Minimums keep a future base refresh from silently restoring vulnerable musl.

# Stage 1: Build dependencies
FROM python:3.15-alpine@sha256:13776e2caf0d34b5e76aedb7cec8682d4912b694e2cfda15ec7391124c1d211b AS builder

WORKDIR /build

# Build toolchain — only needed if a dependency lacks a prebuilt musllinux
# wheel and must compile from source. Lives in the builder stage only and is
# discarded; the runtime image never sees it.
RUN apk add --no-cache \
        "musl>=1.2.6-r3" \
        "musl-utils>=1.2.6-r3" \
        build-base \
        libffi-dev \
        openssl-dev \
        libxml2-dev \
        libxslt-dev \
        cargo

COPY requirements.txt .
RUN python -m pip install --no-cache-dir --upgrade pip==26.3.1 \
    && pip install --no-cache-dir --prefix=/install -r requirements.txt

# Stage 2: Runtime
FROM python:3.15-alpine@sha256:13776e2caf0d34b5e76aedb7cec8682d4912b694e2cfda15ec7391124c1d211b

LABEL maintainer="CouchPotato"
LABEL description="CouchPotato - Automatic Movie Downloader"

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    CP_DOCKER=1 \
    APP_DIR=/app \
    CONFIG_DIR=/config \
    DATA_DIR=/data

# Install minimal runtime dependencies.
# - su-exec is Alpine's lightweight gosu equivalent (drops privileges in the
#   entrypoint after fixing volume ownership).
# - curl is intentionally NOT installed — the HEALTHCHECK uses Python's stdlib
#   urllib instead, avoiding libcurl and its recurring CVEs.
# - libstdc++ is required at runtime by mediainfo and some compiled wheels.
# - 7zip provides `7zz`, rarfile's preferred external tool for extracting
#   RAR archives (VENDORED-07: replaces the vendored unrar2 binaries) so RAR
#   extraction works out of the box in the container without extra setup.
# - c-ares is pulled in transitively; pin it to the patched version to clear
#   CVE-2026-33630 (HIGH, use-after-free/double-free) which fails the Trivy gate.
#   Drop this explicit pin once the base image ships c-ares >= 1.34.8-r0.
# - libcrypto3/libssl3 must stay at or above 3.5.9-r1 to avoid
#   CVE-2026-107496, CVE-2026-88822, CVE-2026-88823, CVE-2026-95691 and
#   CVE-2026-95692 (all MEDIUM). The pinned base image still ships 3.5.9-r0,
#   so this floor is what pulls the fix in from the Alpine repository; keep
#   it for future base refreshes. (The earlier floor, 3.5.8-r0, was for
#   CVE-2026-14456.)
#
#   libuuid is pinned for the same reason, and the package name is the trap.
#   Trivy reports CVE-2026-78408, CVE-2026-78409 and CVE-2026-78410 against
#   "util-linux", which is the SOURCE package. util-linux is not installed
#   here; the only artefact from that source in the runtime image is
#   libuuid. Pinning "util-linux" would install an unrelated package and leave
#   libuuid untouched. The pinned base currently ships libuuid 2.42.3-r1;
#   keep the minimum to protect future base refreshes.
# - zlib must stay at or above 1.4-r0 to avoid CVE-2026-4738 (MEDIUM).
#   The pinned base image still ships 1.3.2-r1, so this floor is what pulls
#   the fix in from the Alpine repository; keep it for future base refreshes.
# - mediainfo pulls in libcurl; require 8.23.0-r0 to fix the vulnerabilities
#   reported against 8.22.0-r0 by the full-severity image scan.
# Upgrade BusyBox and SQLite beyond the base versions when signed fixes
# reach each architecture. Both image scans must pass before release.
RUN apk add --no-cache --upgrade \
        "musl>=1.2.6-r3" \
        "musl-utils>=1.2.6-r3" \
        "busybox>=1.38.0-r9" \
        "busybox-binsh>=1.38.0-r9" \
        "ssl_client>=1.38.0-r9" \
        ca-certificates \
        su-exec \
        mediainfo \
        "libcurl>=8.23.0-r0" \
        libstdc++ \
        7zip \
        "c-ares>=1.34.8-r0" \
        "libcrypto3>=3.5.9-r1" \
        "libssl3>=3.5.9-r1" \
        "libuuid>=2.42.3-r1" \
        "sqlite-libs>=3.54.1-r0" \
        "zlib>=1.4-r0"

# Temporary until the signed Alpine 3.25 arm64 index catches up. Keep the
# normal repository upgrades above and select only missing fixes offline.
RUN --network=none --mount=type=bind,source=docker/alpine-arm64,target=/patches,ro \
    set -eu; \
    if [ "$(apk --print-arch)" = aarch64 ]; then \
        cd /patches; \
        echo 'dcd1b88fddb31f53283903b03ce58619d61a9be1b67359c476c175e9fde4f986  SHA256SUMS' | sha256sum -c -; \
        sha256sum -c SHA256SUMS; \
        set --; \
        for pkg in busybox busybox-binsh ssl_client sqlite-libs; do \
            version=1.38.0-r13; \
            if [ "$pkg" = sqlite-libs ]; then version=3.54.1-r1; fi; \
            if ! apk --repositories-file /dev/null info -e "$pkg>=$version"; then \
                set -- "$@" "./$pkg-$version.apk"; \
            fi; \
        done; \
        if [ "$#" -gt 0 ]; then \
            apk --keys-dir /patches/keys --no-network verify "$@"; \
            apk --keys-dir /patches/keys --no-network --repositories-file /dev/null add "$@"; \
        fi; \
    fi

# Create app user
ARG PUID=1000
ARG PGID=1000
RUN addgroup -g ${PGID} couchpotato \
    && adduser -u ${PUID} -G couchpotato -h ${APP_DIR} -s /bin/sh -D couchpotato

# Copy installed Python packages from builder
COPY --from=builder /install /usr/local

# Remove the package installer from the RUNTIME image.
#
# This is where two "fixable HIGH" Trivy findings actually came from, and they
# are not in this project's dependencies at all:
#
#     /usr/local/lib/python3.14/site-packages/pip/_vendor/vendor.txt
#         msgpack==1.1.2      GHSA-6v7p-g79w-8964
#         setuptools==70.3.0  CVE-2025-47273
#
# pip VENDORS those, the base image ships pip, and Trivy reads the vendored
# manifest. Nothing here declares, imports or installs either one -- which is
# why `pip show` and `importlib.metadata` both report them absent while the
# scanner correctly reports them present. Vendored code is not an installed
# distribution.
#
# Removing pip is the fix and is right on its own merits: this image never
# installs a package at runtime. It also removes setuptools/pkg_resources/wheel
# for the same reason -- build tooling is a recurring CVE surface with no
# runtime purpose here.
#
# Verified: the container still starts healthy, and the app imports nothing
# from any of them (checked across `couchpotato/`, `libs/` and CouchPotato.py).
#
# Note for whoever sees this fail again: a CACHED build hid this for months.
# The layer cache held an older base whose pip vendored unaffected versions, so
# the scan passed while the image that would actually ship was vulnerable. That
# is why the build step above sets `no-cache: true`.
#
# `python*` and `pip3*`, NOT `python3.14`/`pip3.14`: `rm -rf` exits 0 on a path
# that does not exist, so a hardcoded minor version turns this whole step into
# a silent no-op the day `FROM python:3.14-alpine` is bumped -- and pip, with
# the two vendored CVEs this block exists to remove, walks straight back into
# the shipped image with nothing red. A guard that disarms itself on an
# unrelated edit is worse than no guard, because the next person reads it and
# believes it. tests/unit/test_dockerfile_python_version.py pins that no
# version-specific path creeps back in.
RUN rm -rf /usr/local/lib/python*/site-packages/pip \
           /usr/local/lib/python*/site-packages/pip-*.dist-info \
           /usr/local/lib/python*/site-packages/setuptools \
           /usr/local/lib/python*/site-packages/setuptools-*.dist-info \
           /usr/local/lib/python*/site-packages/pkg_resources \
           /usr/local/lib/python*/site-packages/wheel \
           /usr/local/lib/python*/site-packages/wheel-*.dist-info \
           /usr/local/bin/pip /usr/local/bin/pip3 /usr/local/bin/pip3.*

# Copy application code
COPY --exclude=docker/alpine-arm64 --chown=couchpotato:couchpotato . ${APP_DIR}/

# Embed version and build date into version.py
ARG CP_VERSION=dev
RUN python3 -c "import time; f=open('${APP_DIR}/version.py','w'); f.write('VERSION = \'%s\'\nBRANCH = \'master\'\nBUILD_DATE = %d\n' % ('${CP_VERSION}'.lstrip('v'), int(time.time()))); f.close()"

# Create directories
RUN mkdir -p ${CONFIG_DIR} ${DATA_DIR} \
    && chown -R couchpotato:couchpotato ${CONFIG_DIR} ${DATA_DIR}

WORKDIR ${APP_DIR}

VOLUME ["${CONFIG_DIR}", "${DATA_DIR}"]

EXPOSE 5050

HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD python3 -c "import urllib.request; urllib.request.urlopen('http://localhost:5050/', timeout=5)" || exit 1

STOPSIGNAL SIGTERM

COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["python3", "CouchPotato.py", "--console_log", "--data_dir=/data", "--config_file=/config/config.ini"]
