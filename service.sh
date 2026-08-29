#!/system/bin/sh
# 开机一次性把 GPU 静止档位压到最低档（default_pwrlevel = N-1）。
# 无常驻、无文件日志、无通知。结果写内存属性，查询：getprop gpu_fix.result
# 不用 logcat：主缓冲 2MiB，开机后几分钟就被冲掉，查不到。
# 不用 persist. 前缀：那会落盘。

D=/sys/class/kgsl/kgsl-3d0
say() { setprop gpu_fix.result "$1"; }

sleep 5

# 等频率表出现（最多 20s）
i=0
while [ ! -f "$D/gpu_available_frequencies" ] && [ $i -lt 20 ]; do
    sleep 1
    i=$((i + 1))
done
[ -f "$D/gpu_available_frequencies" ] || { say "node missing"; exit 0; }

set -- $(cat "$D/gpu_available_frequencies" 2>/dev/null)
n=$#
[ "$n" -gt 0 ] || { say "empty freq table"; exit 0; }
last=$((n - 1))

# 4 次尝试、间隔 2s，覆盖 vendor perfd 的延迟覆盖（写入窗口 t=5~13s）
i=1
while [ $i -le 4 ]; do
    if ! ( echo "$last" > "$D/default_pwrlevel" ) 2>/dev/null; then
        say "write rejected, abort"
        exit 0
    fi
    sleep 2
    cur=$(cat "$D/default_pwrlevel" 2>/dev/null)
    [ "$cur" = "$last" ] && { say "ok level=$last try=$i"; exit 0; }
    say "overwritten try=$i cur=$cur"
    i=$((i + 1))
done

say "failed level=$last"
exit 0
