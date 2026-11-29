#!/usr/bin/env bash
# Create an ephemeral controlled-v1 signing repository for CI builds.
# The repository is intentionally not committed; it only satisfies the
# Bazel module override required by kernel_platform/MODULE.bazel.
set -euo pipefail

DIR="${HOME}/.config/oneplus15-kernel/signing-v1"
mkdir -p "$DIR"
cd "$DIR"

if [[ ! -f ci-key.pem ]]; then
    openssl req -x509 -newkey rsa:4096 -nodes -days 3650 \
        -keyout ci-key.pem -out ci-cert.pem \
        -subj "/CN=oneplus15-ci-ephemeral/O=CI" >/dev/null 2>&1
    openssl x509 -in ci-cert.pem -outform DER -out ci-cert.x509
    chmod 600 ci-key.pem
fi

cat > MODULE.bazel <<'EOF'
module(
    name = "oneplus15_signing",
    version = "0.0.0-ci",
)
EOF

cat > BUILD.bazel <<'EOF'
package(default_visibility = ["//visibility:public"])

genrule(
    name = "module_key",
    srcs = ["ci-key.pem"],
    outs = ["module-signing-v1.pem"],
    cmd = "cp $(location ci-key.pem) $@",
)

genrule(
    name = "module_cert",
    srcs = ["ci-cert.x509"],
    outs = ["module-signing-v1.x509"],
    cmd = "cp $(location ci-cert.x509) $@",
)

genrule(
    name = "module_cert_pem",
    srcs = ["ci-cert.pem"],
    outs = ["module-signing-v1-cert.pem"],
    cmd = "cp $(location ci-cert.pem) $@",
)
EOF

ls -la
