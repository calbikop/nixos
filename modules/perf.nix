{ config, lib, pkgs, ... }:

let
  oneshot = description: script: {
    inherit description script;
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
  };
in
{
  boot.kernelParams = [
    "intel_pstate=active"
    "nvme_core.default_ps_max_latency_us=0"
    "pcie_aspm.policy=performance"
    "split_lock_detect=off"
    "nowatchdog"
    "nohz_full=1-15"
    "rcu_nocbs=1-15"
  ];

  boot.kernelModules = [ "tcp_bbr" ];
  boot.tmp.useTmpfs = true;
  boot.tmp.tmpfsSize = "50%";

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
    priority = 100;
  };

  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 10;
  };

  boot.kernel.sysctl = {
    "vm.swappiness" = 150;
    "vm.page-cluster" = 0;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.dirty_background_bytes" = 134217728;
    "vm.dirty_bytes" = 536870912;
    "vm.vfs_cache_pressure" = 50;
    "vm.max_map_count" = 1048576;
    "kernel.sched_autogroup_enabled" = 1;
    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.ipv4.tcp_fastopen" = 3;
    "net.core.rmem_max" = 16777216;
    "net.core.wmem_max" = 16777216;
  };

  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}="none"
  '';

  hardware.nvidia.nvidiaPersistenced = lib.mkForce true;

  systemd.services.biko-gpu-performance = oneshot "RTX 4060 al limite maximo de potencia" ''
    for _ in $(seq 1 60); do
      nvidia-smi -L >/dev/null 2>&1 && break
      sleep 0.5
    done
    max=$(nvidia-smi --query-gpu=power.max_limit --format=csv,noheader,nounits 2>/dev/null | head -1 || true)
    cur=$(nvidia-smi --query-gpu=power.limit --format=csv,noheader,nounits 2>/dev/null | head -1 || true)
    if [ -n "''${max:-}" ] && [ -n "''${cur:-}" ]; then
      if awk "BEGIN{exit !($max > $cur)}" 2>/dev/null; then
        nvidia-smi -pl "$max" >/dev/null 2>&1 || true
      fi
    fi
  '';
  systemd.services.biko-gpu-performance.path = [ config.hardware.nvidia.package.bin pkgs.gawk pkgs.coreutils ];

  systemd.services.biko-cpu-performance = oneshot "CPU en modo rendimiento" ''
    for _ in $(seq 1 30); do
      [ -d /sys/devices/system/cpu/intel_pstate ] && break
      sleep 0.2
    done
    for p in /sys/devices/system/cpu/cpufreq/policy*; do
      [ -d "$p" ] || continue
      echo performance > "$p/scaling_governor" 2>/dev/null || true
      echo performance > "$p/energy_performance_preference" 2>/dev/null || true
    done
    [ -e /sys/devices/system/cpu/intel_pstate/hwp_dynamic_boost ] && echo 1 > /sys/devices/system/cpu/intel_pstate/hwp_dynamic_boost 2>/dev/null || true
    [ -e /sys/devices/system/cpu/intel_pstate/no_turbo ] && echo 0 > /sys/devices/system/cpu/intel_pstate/no_turbo 2>/dev/null || true
    [ -e /sys/devices/system/cpu/intel_pstate/max_perf_pct ] && echo 100 > /sys/devices/system/cpu/intel_pstate/max_perf_pct 2>/dev/null || true
  '';

  systemd.services.biko-nvme-performance = oneshot "NVMe sin gestion de energia" ''
    for d in /sys/block/nvme*; do
      [ -w "$d/device/power/control" ] && echo on > "$d/device/power/control" 2>/dev/null || true
    done
  '';
}
