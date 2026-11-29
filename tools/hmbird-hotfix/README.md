# Hmbird BTF Hotfix (KernelSU / Magisk module)

把项目内核上被“无 BTF 放行”的原厂 `oplus_bsp_sched_ext.ko` 热替换成**同一内核构建**
产出的模块，让 `hmbird`（风驰）的 BPF kfunc 能注册，从而恢复 attach。

> 这是运行时替换，不改任何分区；卸载模块或重启后自动回到原厂模块。

## 为什么不能直接“覆盖文件”

`oplus_bsp_sched_ext.ko` 是由 init 在 `post-fs-data` **之前**从 `vendor_dlkm` 加载的。
Magisk/KSU 的挂载发生在 `post-fs-data`，此时模块已经在内存里，覆盖文件不会生效。
所以脚本走的是：

1. 等 init 加载完原厂模块
2. 确认 `refcnt == 0` 后 `rmmod`
3. `insmod` 新模块
4. 重启 `oplusHmbirdBpfManager`，让它重新加载 BPF

## 前置条件

- 内核必须是你要修复的那颗（模块 vermagic 必须匹配）：

  ```bash
  modinfo -F vermagic oplus_bsp_sched_ext.ko
  # 应等于：6.12.119-android16-6-o-ge536034c4967-4k SMP preempt mod_unload modversions aarch64
  ```

- 模块必须包含 `.BTF` 节（`readelf -S ... | grep .BTF`）
- 模块必须是**同一源码/配置**构建，否则 BTF 仍不匹配

## 打包

```bash
./package.sh /path/to/oplus_bsp_sched_ext.ko
# 生成 ../hmbird-btf-hotfix.zip
```

## 安装与验证

1. KernelSU / Magisk 里安装 zip，重启
2. 查看日志：

   ```bash
   adb shell su -c 'cat /data/local/tmp/hmbird_hotfix.log'
   ```

3. 验证：

   ```bash
   adb shell su -c 'ls /sys/kernel/btf | grep sched_ext'      # 应出现
   adb shell su -c 'cat /proc/oplus_hmbird/scene_stat'         # hmbird_II load_ret=1
   adb shell su -c 'cat /sys/kernel/sched_ext/state'           # 进游戏后 enabled
   ```

4. 开三角洲，`/proc/oplus_hmbird/manager_info` 应出现 attach。

## SELinux

如果日志里 `insmod failed` 且 dmesg 有 avc denied，可临时验证：

```bash
adb shell su -c 'setenforce 0'
```

确认可用后，给 root 域加策略（Magisk 示例）：`magiskpolicy --live "allow magisk kernel:system module_load;"`。
KernelSU 下一般 su 域已允许 `insmod`，若被拒需用 `ksud sepolicy` 或 SUSFS 相关工具补规则。

## 回退

- 模块内卸载 → 下次重启自动回到原厂模块
- 或者直接重启，再 `lsmod | grep sched_ext` 确认加载的是原厂版本

## 失败说明

如果 `BTF registered` 出现但 `load_ret` 仍不是 1，说明 `/system_ext/bin/oplusHmbirdBpfManager`
的 BPF 程序与 6.12.119 的 `struct sched_ext_ops`/CO-RE 不兼容——这部分源码不在仓库里，
热替换无法解决，需要等上游移植或回到原厂 boot.img。
