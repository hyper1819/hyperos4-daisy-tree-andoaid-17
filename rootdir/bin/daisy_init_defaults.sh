#!/system/bin/sh
# Daisy (Mi A2 Lite SDM625) HyperOS 4 Fast-Boot & Play Certification Defaults (v34)

# 1. Instant non-blocking per-boot kernel / VM / I/O / GPU / property baseline
setprop debug.stagefright.ccodec 1
setprop ro.telephony.default_network 9,9
setprop ro.vendor.radio.5g 0
setprop persist.radio.sa.user.enabled 0
setprop persist.sys.5g.indicator0 0
setprop persist.sys.5g.indicator1 0
setprop persist.vendor.radio.flexmap_type dds
setprop persist.vendor.radio.enable_temp_dds false
setprop persist.radio.multisim.config dsds
setprop persist.vendor.radio.multisim.config dsds
setprop ro.surface_flinger.supports_background_blur 0
setprop persist.sys.background_blur_supported false
setprop persist.sys.background_blur_setting 0
setprop persist.sys.background_blur_enable 0
setprop ro.miui.has_real_blur 0
setprop ro.miui.has_blur 0
setprop persist.sys.real_blur_minify 0
setprop persist.sys.computility.cpulevel 2
setprop persist.sys.computility.gpulevel 2
setprop persist.sys.computilityV2.cpulevel 2
setprop persist.sys.computilityV2.gpulevel 2
setprop persist.sys.computilityV2.devicelevel 2
setprop persist.sys.feature.island 1
setprop persist.sys.feature.island.animation true
setprop persist.sys.feature.island.shader false
setprop persist.sys.xring_extm.enable false

# Spoof verified boot state via resetprop if KernelSU binary is present (Play Integrity helper)
for rp in /data/adb/ksu/bin/resetprop /sbin/resetprop /vendor/bin/resetprop; do
    if [ -x "$rp" ]; then
        "$rp" -n ro.boot.verifiedbootstate green 2>/dev/null
        "$rp" -n ro.boot.flash.locked 1 2>/dev/null
        "$rp" -n ro.boot.vbmeta.device_state locked 2>/dev/null
        "$rp" -n ro.boot.veritymode enforcing 2>/dev/null
        "$rp" -n ro.build.version.security_patch 2026-06-01 2>/dev/null
        "$rp" -n ro.vendor.build.type user 2>/dev/null
        break
    fi
done

echo 90 > /proc/sys/vm/swappiness 2>/dev/null
echo 0 > /proc/sys/vm/page-cluster 2>/dev/null
echo 80 > /proc/sys/vm/vfs_cache_pressure 2>/dev/null
echo 32768 > /proc/sys/vm/extra_free_kbytes 2>/dev/null
echo 16384 > /proc/sys/vm/min_free_kbytes 2>/dev/null
echo 5 > /proc/sys/vm/dirty_background_ratio 2>/dev/null
echo 15 > /proc/sys/vm/dirty_ratio 2>/dev/null

# Kernel scheduler & eMMC I/O tuning for smooth 60Hz UI on MSM8953
echo noop > /sys/block/mmcblk0/queue/scheduler 2>/dev/null
echo 128 > /sys/block/mmcblk0/queue/read_ahead_kb 2>/dev/null
echo 0 > /sys/block/mmcblk0/queue/add_random 2>/dev/null
echo 2 > /sys/block/mmcblk0/queue/rq_affinity 2>/dev/null
echo 0 > /sys/block/mmcblk0/queue/iostats 2>/dev/null
echo 85 > /proc/sys/kernel/sched_upmigrate 2>/dev/null
echo 70 > /proc/sys/kernel/sched_downmigrate 2>/dev/null
echo 1 > /proc/sys/kernel/sched_autogroup_enabled 2>/dev/null
echo "0:1689600 1:1689600 2:1689600 3:1689600 4:1401600 5:1401600 6:1401600 7:1401600" > /sys/module/cpu_boost/parameters/input_boost_freq 2>/dev/null
echo 120 > /sys/module/cpu_boost/parameters/input_boost_ms 2>/dev/null
echo 1 > /sys/module/cpu_boost/parameters/sched_boost_on_input 2>/dev/null
echo 6 > /sys/class/kgsl/kgsl-3d0/default_pwrlevel 2>/dev/null
echo 70 > /sys/class/kgsl/kgsl-3d0/idle_timer 2>/dev/null

# Ensure 2GB ZRAM (lz4) for maximum background app retention & lag-free foreground
if [ -b /dev/block/zram0 ]; then
    ZSZ=$(cat /sys/block/zram0/disksize 2>/dev/null)
    if [ "${ZSZ:-0}" -lt 2000000000 ]; then
        swapoff /dev/block/zram0 2>/dev/null
        echo 1 > /sys/block/zram0/reset 2>/dev/null
        echo lz4 > /dev/block/zram0/comp_algorithm 2>/dev/null
        echo 2147483648 > /sys/block/zram0/disksize 2>/dev/null
        mkswap /dev/block/zram0 >/dev/null 2>&1
        swapon -p 32758 /dev/block/zram0 2>/dev/null
    fi
fi

# 2. One-time Settings/PM setup (runs synchronously so oneshot init doesn't kill subshell)
MARKER=/data/system/daisy_v37c_init_done
if [ ! -f "$MARKER" ]; then
    # Normalize any stale 5G preferred_network_mode (e.g. 32/33) to native 2G/3G/4G (9,9)
    CUR_NET=$(settings get global preferred_network_mode 2>/dev/null)
    case "$CUR_NET" in
        *32*|*33*|*23*|*24*|*25*|*26*|*27*|*28*|*29*|*30*|*31*)
            settings put global preferred_network_mode 9,9 >/dev/null 2>&1
            settings put global preferred_network_mode1 9 >/dev/null 2>&1
            settings put global preferred_network_mode2 9 >/dev/null 2>&1
            ;;
    esac
    SOFTAP_XML=/data/misc_ce/0/apexdata/com.android.wifi/WifiConfigStoreSoftAp.xml
    if [ -f "$SOFTAP_XML" ] && grep -qE 'value="2007"|80211axEnabled.*true|80211beEnabled.*true|name="Band" value="3"' "$SOFTAP_XML" 2>/dev/null; then
        rm -f "$SOFTAP_XML" 2>/dev/null
    fi
    pm enable --user 0 com.miui.face >/dev/null 2>&1
    pm enable --user 0 com.miui.aod >/dev/null 2>&1
    pm enable --user 0 com.xiaomi.account >/dev/null 2>&1
    pm enable --user 0 com.miui.mediaviewer >/dev/null 2>&1
    settings put system notification_focus_protocol 3 >/dev/null 2>&1
    settings put system aod_mode 1 >/dev/null 2>&1
    settings put system aod_tap_to_show_mode 1 >/dev/null 2>&1
    settings put secure aod_mode 1 >/dev/null 2>&1
    settings put secure full_screen_aod_notification 1 >/dev/null 2>&1
    settings put secure doze_enabled 1 >/dev/null 2>&1
    settings put secure doze_always_on 1 >/dev/null 2>&1
    settings put secure doze_tap_gesture 1 >/dev/null 2>&1
    settings put system screen_brightness_mode 0 >/dev/null 2>&1
    settings put system screen_brightness 128 >/dev/null 2>&1
    settings put system haptic_feedback_enabled 1 >/dev/null 2>&1
    settings put system haptic_feedback_intensity 1 >/dev/null 2>&1
    settings put global background_blur_enable 0 >/dev/null 2>&1
    settings put global disable_window_blurs 1 >/dev/null 2>&1
    settings put global transition_animation_scale 0.75 >/dev/null 2>&1
    settings put global window_animation_scale 0.75 >/dev/null 2>&1
    settings put global animator_duration_scale 0.75 >/dev/null 2>&1
    settings put global development_settings_enabled 0 >/dev/null 2>&1
    settings put secure user_setup_complete 1 >/dev/null 2>&1
    settings put global device_provisioned 1 >/dev/null 2>&1
    mkdir -p /data/system 2>/dev/null
    touch "$MARKER" 2>/dev/null
    for p in miui.systemui.plugin com.miui.aod com.android.incallui com.android.deskclock com.android.systemui com.miui.home com.android.settings com.android.phone com.xiaomi.account; do
        cmd package compile -m speed-profile "$p" >/dev/null 2>&1
    done
fi
exit 0
