# gpu-pwrlevel-fix

开机一次性把高通 Adreno GPU 的**静止档位**压到最低档，解决手机搁着不动时 GPU 停在中间频率的问题。

## 原理

`default_pwrlevel` 是 kgsl 里 governor **没有活跃 busy 采样时的回落档位**，不只是上电初始值。所以会出现一个反直觉的现象：

- 静止 → governor 无采样 → 停在 `default_pwrlevel` 那一档（例如 222MHz）
- 滑动 → governor 主动计算 → 帧间反而掉到真实最低档（160MHz）

本模块把 `default_pwrlevel` 设为 `N-1`（N = `gpu_available_frequencies` 的档位数），静止档位即最低档。

## 适用

- 高通平台 / Adreno GPU，内核走 kgsl 驱动（`/sys/class/kgsl/kgsl-3d0/`）
- 已 root：Magisk 或 KernelSU
- 已实测：Xiaomi nezha（SM8850，澎湃OS 4 / Android 17），`num_pwrlevels=18`，静止档位 17 = 160MHz

## 安装

1. Releases 页面下载 `gpu-pwrlevel-fix_vX.Y.zip`
2. Magisk App 或 KernelSU Manager 刷入
3. 重启

## 验证

```sh
getprop gpu_fix.result        # 期望：ok level=17 try=1
cat /sys/class/kgsl/kgsl-3d0/default_pwrlevel
cat /sys/class/kgsl/kgsl-3d0/gpuclk
```

`gpu_fix.result` 的取值：

| 值 | 含义 |
|---|---|
| `ok level=N try=M` | 成功，第 M 次写入生效 |
| `write rejected, abort` | 节点不可写或内核拒绝了写入值 |
| `node missing` | 找不到 `gpu_available_frequencies`，非 kgsl 设备 |
| `empty freq table` | 频率表为空 |
| `failed level=N` | 4 次写入都被系统覆盖 |

## 为什么不用 logcat

HyperOS 上 logcat 主缓冲 2MiB，开机约 6 分钟就被冲满，开机时刻的日志查不到。改用 `setprop` 存内存属性：不落盘、不唤醒任何服务，随时可查。刻意不用 `persist.` 前缀，那会写 `/data/property`。

## 能耗

一次性执行，开机约 13 秒内结束，无常驻进程、无日志文件、无通知。模块自身开销为零。

## 与原版的关系

基于 [myttkp](https://github.com) 的 `gpu_pwrlevel_fix` 精简重写，去掉了文件日志、开机通知、通知栏提醒和 `mkdir` 原子锁（锁目录留在 `/data/local/tmp` 会跨重启残留，导致模块永久静默失效），并把可观测手段改为内存属性。
