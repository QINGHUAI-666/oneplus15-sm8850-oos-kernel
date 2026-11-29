#!/usr/bin/env bash
# Fetch the prebuilt toolchains listed in oneplus_15.xml that are not part of
# the snapshot repository. Pinned revisions come from the manifest.
set -euo pipefail

KP="${1:-kernel_platform}"
mkdir -p "$KP/prebuilts"

clone_at() {
    local url="$1" sha="$2" dest="$3"
    echo "== $dest"
    echo "   $url @ $sha"
    rm -rf "$dest"
    mkdir -p "$dest"
    git -C "$dest" init -q
    git -C "$dest" remote add origin "$url"
    if ! git -C "$dest" fetch -q --depth 1 origin "$sha"; then
        echo "   depth-1 fetch failed, retrying full fetch of the pinned commit"
        git -C "$dest" fetch -q origin "$sha"
    fi
    git -C "$dest" checkout -q FETCH_HEAD
    git -C "$dest" log -1 --format='   HEAD %H'
}

clone_at https://android.googlesource.com/kernel/prebuilts/build-tools \
    811c6e2938d53b3c318d7635b03931601a68c765 "$KP/prebuilts/kernel-build-tools"
clone_at https://git.codelinaro.org/clo/la/kernel_platform/prebuilts/build-tools \
    951b0e9b947327fe485b2553faef2ed34f8e148d "$KP/prebuilts/build-tools"
clone_at https://git.codelinaro.org/clo/la/kernel_platform/prebuilts/clang-tools \
    8d2e8177f56ed0543cc8866ecad6f9f32f25fffe "$KP/prebuilts/clang-tools"
clone_at https://git.codelinaro.org/clo/la/kernel_platform/prebuilts/jdk/jdk11 \
    6534511b85c006a29ee80870b4a6ccf87adba128 "$KP/prebuilts/jdk/jdk11"
clone_at https://git.codelinaro.org/clo/la/kernel_platform/toolchain/prebuilts/ndk/r26 \
    e535051ebc04204cec44bde38f62385d63180388 "$KP/prebuilts/ndk-r26"
clone_at https://git.codelinaro.org/clo/la/kernelplatform/prebuilts-master/clang/host/linux-x86 \
    e6e84a60b1b4b68ee7de5a66fa63fc95fe9fe131 "$KP/prebuilts/clang/host/linux-x86"
clone_at https://git.codelinaro.org/clo/la/kernelplatform/prebuilts/gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8 \
    92f8fa6897cf88a2fe857287682a089e9b53dca5 "$KP/prebuilts/gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8"
# The pinned rust revision only ships 1.82.0.p1, but common/build.config.constants
# asks for 1.82.0.p2. The branch tip carries it.
clone_at https://android.googlesource.com/platform/prebuilts/rust \
    refs/heads/main-kernel-2025 "$KP/prebuilts/rust"

# Linkfiles that repo(1) would normally create from the manifest.
mkdir -p "$KP/build/prebuilts"
ln -sfn ../../prebuilts/kernel-build-tools "$KP/build/prebuilts/kernel-build-tools"
ln -sfn ../../prebuilts/build-tools "$KP/build/prebuilts/build-tools"
ln -sfn ../../prebuilts/clang-tools "$KP/build/prebuilts/clang-tools"

echo
echo "prebuilts ready:"
ls -la "$KP/prebuilts"
