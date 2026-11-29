# 风驰（Hmbird）在项目内核上失效的分析与修复

## 结论

`oplus_bsp_sched_ext.ko`（风驰 Hmbird II 调度的内核侧 kfunc 提供者）**能加载**，但
**模块 BTF 无法注册**，导致用户态 `oplusHmbirdBpfManager` 加载 BPF 调度器失败
（`/proc/oplus_hmbird/scene_stat` → `load_ret=-6`），风驰无法 attach。

## 原因链

1. 原厂 `.ko` 的 `.BTF` 是以 **Linux 6.12.69 原厂 vmlinux BTF** 为 base 的 split BTF
2. 项目内核为 6.12.118/119，vmlinux BTF 完全不同
3. `CONFIG_MODULE_ALLOW_BTF_MISMATCH=y` 让模块**带病加载**（不注册 BTF），所以
   `lsmod` 能看到模块、`/proc/game_opt` 也存在
4. `hmbird_kfunc.c` 用 `register_btf_kfunc_id_set()` 注册 60+ 个 `hb_bpf_*` kfunc；
   模块 BTF 缺失 → kfunc 不存在 → BPF 调度器 load 失败
5. `oplusHmbirdBpfManager` 重试 5 次后退出，`/sys/kernel/sched_ext/state=disabled`

## 固件实测（PLK110_17.0.1.201(CN01)）

| 项 | 值 |
|---|---|
| 原厂内核 | `6.12.69-android16-6-g5fd39602326e-ab16372235-4k` |
| 模块位置 | `vendor_dlkm:/lib/modules/oplus_bsp_sched_ext.ko`（`modules.load` 第 202 项） |
| 模块大小 | 442,112 字节，含 `.BTF`/`.BTF_ids`，未签名 |
| vermagic | `6.12.69-android16-6-o-gd49c9d7602d2-4k` |
| 游戏栈加载顺序 | `sched_ext` → `game_opt` → `geas_cpu` → `geas_system` → `geas_data` |
| vendor_boot ramdisk | 有同字节拷贝，但不在 `modules.load` 中 |

项目内核 6.12.119 上实测：`load_ret=-6`、`attach_ret=0`、模块 BTF 未注册、
`/sys/kernel/btf` 仅有 `vmlinux`。

## 修复方式

必须让 `oplus_bsp_sched_ext.ko` 与内核 vmlinux BTF 匹配，两条路：

1. **热替换（推荐，不改分区）**：同一次构建产出 `.ko`，用 KernelSU/Magisk 模块在开机
   早期 `rmmod` 原厂模块并 `insmod` 新模块，再重启 `oplusHmbirdBpfManager`。
   见 `tools/hmbird-hotfix/`。
2. **替换 vendor_dlkm**：重编模块后重建 `vendor_dlkm.img` 并重签 AVB，刷入 vendor_dlkm。
   风险更高，需完整备份。

仅重刷 `boot.img`（项目 release 的方式）不会修复风驰：`/vendor_dlkm` 仍是原厂 6.12.69
模块。

## CI 构建

`.github/workflows/build-canoe.yml` 在 GitHub Actions 上：

1. 拉取 `oneplus_15.xml` 中缺失的 prebuilts（clang / build-tools / kernel-build-tools 等）
2. 生成临时签名模块（`tools/ci/make-signing-repo.sh`）
3. `tools/bazel build //soc-repo:canoe_perf_dist`
4. 上传 `boot.img`、`vendor_boot.img`、`vendor_dlkm.img`、`oplus_bsp_sched_ext.ko`

构建产物中的 `oplus_bsp_sched_ext.ko` 与同次构建的内核 BTF 匹配，可用于热替换模块。
