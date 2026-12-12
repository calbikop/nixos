{ lib, pkgs, ... }:

{
  networking.networkmanager.dns = "systemd-resolved";
  networking.networkmanager.settings = {
    connection = {
      "wifi.cloned-mac-address" = "random";
      "ethernet.cloned-mac-address" = "random";
      "ipv6.ip6-privacy" = 2;
      "ipv4.ignore-auto-dns" = "true";
      "ipv6.ignore-auto-dns" = "true";
    };
    device = {
      "wifi.scan-rand-mac-address" = "yes";
    };
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = "9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net 2620:fe::fe#dns.quad9.net";
      Domains = "~.";
      DNSOverTLS = "yes";
      DNSSEC = "allow-downgrade";
      LLMNR = "no";
      MulticastDNS = "no";
    };
  };

  services.avahi.enable = lib.mkDefault false;
  services.printing.enable = lib.mkDefault false;

  networking.firewall = {
    allowedTCPPorts = lib.mkForce [ ];
    allowedUDPPorts = lib.mkForce [ ];
    logRefusedConnections = false;
  };

  systemd.coredump.enable = false;
  boot.tmp.useTmpfs = true;

  boot.kernel.sysctl = {
    "kernel.kptr_restrict" = 2;
    "kernel.dmesg_restrict" = 1;
    "kernel.unprivileged_bpf_disabled" = 1;
    "net.core.bpf_jit_harden" = 2;
    "kernel.yama.ptrace_scope" = 2;
    "kernel.kexec_load_disabled" = 1;
    "kernel.perf_event_paranoid" = 3;
    "kernel.sysrq" = 0;
    "fs.protected_hardlinks" = 1;
    "fs.protected_symlinks" = 1;
    "fs.protected_fifos" = 2;
    "fs.protected_regular" = 2;
    "net.ipv4.conf.all.rp_filter" = 1;
    "net.ipv4.conf.default.rp_filter" = 1;
    "net.ipv4.conf.all.accept_redirects" = 0;
    "net.ipv4.conf.default.accept_redirects" = 0;
    "net.ipv4.conf.all.send_redirects" = 0;
    "net.ipv4.conf.all.accept_source_route" = 0;
    "net.ipv6.conf.all.accept_redirects" = 0;
    "net.ipv6.conf.all.use_tempaddr" = 2;
    "net.ipv6.conf.default.use_tempaddr" = 2;
    "net.ipv4.tcp_timestamps" = 0;
    "net.ipv4.tcp_syncookies" = 1;
    "net.ipv4.conf.all.log_martians" = 0;
  };

  boot.blacklistedKernelModules = [
    "dccp"
    "sctp"
    "rds"
    "tipc"
    "ax25"
    "netrom"
    "rose"
    "cramfs"
    "freevxfs"
    "jffs2"
    "hfs"
    "hfsplus"
    "firewire-core"
  ];
}
