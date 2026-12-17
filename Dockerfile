# Pinned to an exact ubi9/openjdk-21-runtime build, not `latest` and not the
# floating `1.24` line tag. The line tag moves under us: the running image was
# found on a stale 1.24 build still carrying RHEL 9.8 RPMs (libxml2
# 2.9.13-14.el9_8.5, curl 7.76.1-40.el9_8.7, krb5-libs 1.21.1-10.el9_8, ...), so a
# base CVE arrived as a scanner finding with no diff to review.
# 1.24-5.1795165349 carried the RHEL 9.9 package fixes (libxml2 2.9.13-18.el9_9.1,
# curl 7.76.1-44.el9_9.1, krb5-libs 1.21.1-10.el9_9.2, util-linux 2.37.4-28.el9_9.1)
# but still shipped ca-certificates 2025.2.80_v9.0.305-91.el9 (CVE-2026-114406).
# 1.24-6 ships ca-certificates 2026.2.92_v9.0.319-90.3.el9_8, the fixed build.
# Re-pin here when the line moves again.
FROM registry.access.redhat.com/ubi9/openjdk-21-runtime:1.24-6

USER 0

ARG SIGNAL_CLI_VERSION=0.14.10
ENV SIGNAL_CLI_CONFIG_DIR=/var/lib/signal-cli \
    HOME=/var/lib/signal-cli

# 1. Install tar and gzip to extract the JVM distribution
# 2. Download the AsamK/signal-cli JVM package - NOT the -Linux-native one. That
#    archive is a GraalVM native image built for x86-64-v3, so it needs avx2/bmi2/fma.
#    The host this runs on is an Intel Atom C3758, which has none of them, so the
#    binary cannot execute there: the image builds and pulls fine and then the
#    container never starts. The JVM build is bytecode and runs on any x86-64.
# 3. Configure GID 0 permissions for OpenShift arbitrary UID compatibility
RUN microdnf install -y tar gzip && \
    microdnf clean all && \
    curl -fsSL "https://github.com/AsamK/signal-cli/releases/download/v${SIGNAL_CLI_VERSION}/signal-cli-${SIGNAL_CLI_VERSION}.tar.gz" \
    | tar -xz -C /opt && \
    ln -s /opt/signal-cli-${SIGNAL_CLI_VERSION}/bin/signal-cli /usr/local/bin/signal-cli && \
    mkdir -p /var/lib/signal-cli && \
    chgrp -R 0 /var/lib/signal-cli /opt/signal-cli-${SIGNAL_CLI_VERSION} && \
    chmod -R g+rwX /var/lib/signal-cli /opt/signal-cli-${SIGNAL_CLI_VERSION}

WORKDIR /var/lib/signal-cli

# Standard UBI non-root user (UID 185, GID 0), as in the original build.
USER 185

EXPOSE 8080

ENTRYPOINT ["signal-cli", "--config", "/var/lib/signal-cli", "daemon", "--http", "0.0.0.0:8080"]
