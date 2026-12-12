{ config, lib, pkgs, ... }:

let
  llama = pkgs.llama-cpp.override { cudaSupport = true; };

  iaServe = pkgs.writeShellScriptBin "ia-serve" ''
    set -eu
    [ "$#" -ge 1 ] || { echo "uso: ia-serve modelo.gguf [args de llama-server]" >&2; exit 2; }
    model="$1"
    shift
    exec ${pkgs.util-linux}/bin/taskset -c "''${CPUS:-0,2,4,6,8,10}" \
      ${llama}/bin/llama-server \
      -m "$model" \
      -ngl "''${NGL:-99}" \
      -c "''${CTX:-8192}" \
      -t "''${THREADS:-6}" \
      --host 127.0.0.1 --port "''${PORT:-8080}" \
      "$@"
  '';

  iaChat = pkgs.writeShellScriptBin "ia-chat" ''
    set -eu
    [ "$#" -ge 1 ] || { echo "uso: ia-chat modelo.gguf [args de llama-cli]" >&2; exit 2; }
    model="$1"
    shift
    exec ${pkgs.util-linux}/bin/taskset -c "''${CPUS:-0,2,4,6,8,10}" \
      ${llama}/bin/llama-cli \
      -m "$model" \
      -ngl "''${NGL:-99}" \
      -c "''${CTX:-8192}" \
      -t "''${THREADS:-6}" \
      "$@"
  '';
in
{
  imports = [
    ../modules/base.nix
  ];

  networking.hostName = "ia";
  networking.networkmanager.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;

  my.home = {
    subvol = "@home-ia";
    models = true;
  };

  boot.kernelParams = [
    "mitigations=off"
    "nowatchdog"
    "nmi_watchdog=0"
    "audit=0"
    "quiet"
    "loglevel=3"
    "transparent_hugepage=always"
    "intel_pstate=active"
    "pcie_aspm.policy=performance"
    "nvme_core.default_ps_max_latency_us=0"
    "split_lock_detect=off"
    "nvidia_drm.modeset=1"
    "nvidia_drm.fbdev=1"
    "nvidia.NVreg_EnableGpuFirmware=1"
    "nvidia.NVreg_MobileEnableGpuPowerManagement=0"
    "nvidia.NVreg_UsePageAttributeTable=1"
  ];

  boot.kernelModules = [ "nvidia" "nvidia_uvm" "nvidia_drm" "nvidia_modeset" "coretemp" ];
  boot.kernel.sysctl = {
    "vm.swappiness" = 1;
    "vm.overcommit_memory" = 1;
    "vm.max_map_count" = 1048576;
    "vm.compaction_proactiveness" = 0;
    "vm.zone_reclaim_mode" = 0;
    "vm.vfs_cache_pressure" = 50;
    "kernel.numa_balancing" = 0;
    "kernel.sched_autogroup_enabled" = 0;
  };

  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    powerManagement.enable = false;
    nvidiaSettings = false;
    nvidiaPersistenced = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  powerManagement.cpuFreqGovernor = "performance";
  systemd.services.ia-cpu-performance = {
    description = "CPU en modo rendimiento";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for p in /sys/devices/system/cpu/cpufreq/policy*; do
        [ -d "$p" ] || continue
        echo performance > "$p/scaling_governor" 2>/dev/null || true
        echo performance > "$p/energy_performance_preference" 2>/dev/null || true
      done
      [ -e /sys/devices/system/cpu/intel_pstate/no_turbo ] && echo 0 > /sys/devices/system/cpu/intel_pstate/no_turbo 2>/dev/null || true
      [ -e /sys/devices/system/cpu/intel_pstate/max_perf_pct ] && echo 100 > /sys/devices/system/cpu/intel_pstate/max_perf_pct 2>/dev/null || true
    '';
  };

  systemd.services.ia-gpu-performance = {
    description = "RTX 4060 al limite maximo de potencia";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" "nvidia-persistenced.service" ];
    path = [ config.hardware.nvidia.package.bin pkgs.gawk pkgs.coreutils ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for _ in $(seq 1 60); do
        nvidia-smi -L >/dev/null 2>&1 && break
        sleep 0.5
      done
      max=$(nvidia-smi --query-gpu=power.max_limit --format=csv,noheader,nounits 2>/dev/null | head -1 || true)
      [ -n "''${max:-}" ] && nvidia-smi -pl "$max" >/dev/null 2>&1 || true
    '';
  };

  services.udev.extraRules = ''
    ACTION=="add|change", KERNEL=="nvme[0-9]*n[0-9]*", ATTR{queue/scheduler}="none"
  '';

  security.pam.loginLimits = [
    { domain = "*"; item = "memlock"; type = "-"; value = "unlimited"; }
    { domain = "*"; item = "nofile"; type = "-"; value = "1048576"; }
  ];

  services.ollama = {
    enable = true;
    package = pkgs.ollama-cuda;
    host = "127.0.0.1";
    environmentVariables = {
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
      OLLAMA_NUM_PARALLEL = "1";
      OLLAMA_MAX_LOADED_MODELS = "1";
      OLLAMA_KEEP_ALIVE = "30m";
    };
  };

  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = true;
      PermitRootLogin = "no";
      KbdInteractiveAuthentication = false;
      X11Forwarding = false;
      MaxAuthTries = 3;
      AllowUsers = [ "biko" ];
    };
  };
  services.fail2ban.enable = true;
  networking.firewall.allowedTCPPorts = [ 22 ];

  services.journald.storage = "volatile";
  systemd.coredump.enable = false;
  nix.gc.automatic = false;
  nix.settings.auto-optimise-store = lib.mkForce false;
  documentation.man.enable = false;
  documentation.doc.enable = false;
  documentation.info.enable = false;
  security.polkit.enable = true;

  environment.systemPackages = [
    llama
    iaServe
    iaChat
    pkgs.tmux
    pkgs.nvtopPackages.nvidia
    pkgs.python3Packages.huggingface-hub
    pkgs.git-lfs
    config.hardware.nvidia.package.bin
  ];
}
