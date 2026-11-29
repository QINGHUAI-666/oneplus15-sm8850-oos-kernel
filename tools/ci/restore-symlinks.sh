#!/usr/bin/env bash
# The snapshot repository lost a few symlinks that the manifest layout keeps in
# the upstream projects. Recreate the ones that the build needs.
set -euo pipefail

ROOT="${1:-.}"
cd "$ROOT"

mkdir -p kernel_platform/build/kernel
ln -sfn ../../oplus/bazel kernel_platform/build/kernel/oplus

mkdir -p vendor/oplus/kernel/charger/test-kit
ln -sfn ../../../../../kernel_platform/common/drivers/gpio/gpiolib.h \
        vendor/oplus/kernel/charger/test-kit/gpiolib.h
ln -sfn ../../../../../kernel_platform/soc-repo/drivers/pinctrl/qcom/pinctrl-msm.h \
        vendor/oplus/kernel/charger/test-kit/pinctrl-msm.h

echo "restored symlinks:"
ls -la kernel_platform/build/kernel/oplus
ls -la vendor/oplus/kernel/charger/test-kit/gpiolib.h
ls -la vendor/oplus/kernel/charger/test-kit/pinctrl-msm.h
