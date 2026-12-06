# syntax=docker/dockerfile:1.7

FROM ghcr.io/jdx/mise:2026.12.4@sha256:4a17663483f4ca51d52fb5cee31ad9bff217ea484f4f20739aea8e08b51c29cd AS mise

FROM ghcr.io/actions/actions-runner:2.338.2 AS toolchain

ARG APT_MIRROR="https://ftp.udx.icscoe.jp/Linux/ubuntu"

LABEL org.opencontainers.image.source="https://github.com/kurotch-homelab/runner-image" \
      org.opencontainers.image.description="Minimal GitHub Actions runner image for Actions Runner Controller" \
      org.opencontainers.image.licenses="MIT"

USER root

# Keep the upstream image small while supplying the runtime library required
# by pnpm 11's standalone executable. Ubuntu archive and security suites are
# both served by the official ICSCoE mirror.
RUN set -eux; \
    test "$(dpkg --print-architecture)" = "amd64"; \
    rm -f /etc/apt/sources.list.d/git-core-ubuntu-ppa-*.list \
          /etc/apt/sources.list.d/git-core-ubuntu-ppa-*.sources; \
    for source_file in \
      /etc/apt/sources.list \
      /etc/apt/sources.list.d/*.list \
      /etc/apt/sources.list.d/*.sources; do \
      [ -f "${source_file}" ] || continue; \
      sed -E -i \
        -e "s|https?://([a-z0-9.-]+\\.)?archive\\.ubuntu\\.com/ubuntu/?|${APT_MIRROR}|g" \
        -e "s|https?://security\\.ubuntu\\.com/ubuntu/?|${APT_MIRROR}|g" \
        "${source_file}"; \
    done; \
    grep -R -F "${APT_MIRROR}" /etc/apt; \
    apt-get update; \
    apt-get install -y --no-install-recommends libatomic1 unzip xz-utils; \
    test -e /usr/lib/x86_64-linux-gnu/libatomic.so.1; \
    rm -rf /var/lib/apt/lists/*

COPY --from=mise /usr/local/bin/mise /usr/local/bin/mise

# ARC overlays _work with an empty volume on every job.
ENV RUNNER_TOOL_CACHE=/opt/hostedtoolcache \
    MISE_DATA_DIR=/opt/mise \
    MISE_GLOBAL_CONFIG_FILE=/opt/runner-tools/mise.toml
RUN install -d -o runner -g runner "$RUNNER_TOOL_CACHE" "$MISE_DATA_DIR" /opt/runner-tools/bin
USER runner

FROM toolchain AS runner
COPY mise.toml mise.lock /opt/runner-tools/
RUN --mount=type=cache,target=/home/runner/.cache/mise,uid=1001,gid=1001 \
    cd /opt/runner-tools && mise install --locked
RUN --mount=type=bind,source=scripts/install-runner-tools,target=/tmp/install-runner-tools \
    bash /tmp/install-runner-tools
COPY --chmod=0755 scripts/verify-runner-tools /usr/local/bin/verify-runner-tools

ENV JAVA_HOME=/opt/runner-tools/bin/jdk
ENV PATH="/opt/runner-tools/bin:/opt/runner-tools/bin/jdk/bin:${PATH}"
