{ config, lib, pkgs, ... }:

{
  imports = [
    ../modules/base.nix
    ../modules/gpu.nix
    ../modules/desktop.nix
    ../modules/audio.nix
    ../modules/privacy.nix
    ../modules/lockdown.nix
    ../modules/opsec-routing.nix
  ];

  networking.networkmanager.enable = true;

  my.home = {
    tmpfsSize = "6G";
    export = true;
  };

  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };
  users.users.biko.extraGroups = [ "wireshark" ];

  opsec.routes = [
    { bin = "nmap"; package = pkgs.nmap; via = "vpn"; }
    { bin = "msfconsole"; package = pkgs.metasploit; via = "vpn"; }
    { bin = "burpsuite"; package = pkgs.burpsuite; via = "vpn"; }
    { bin = "sqlmap"; package = pkgs.sqlmap; via = "tor"; }
    { bin = "nikto"; package = pkgs.nikto; via = "vpn"; }
    { bin = "gobuster"; package = pkgs.gobuster; via = "vpn"; }
    { bin = "ffuf"; package = pkgs.ffuf; via = "vpn"; }
    { bin = "hydra"; package = pkgs.thc-hydra; via = "vpn"; }
    { bin = "librewolf"; package = pkgs.librewolf; via = "tor"; }
    { bin = "mitmproxy"; package = pkgs.mitmproxy; via = "direct"; }
  ];

  environment.systemPackages = with pkgs; [
    john
    hashcat
    aircrack-ng
    bettercap
    zap
    netexec
    impacket
    enum4linux-ng
    smbmap
    masscan
    seclists
    wpscan
    responder
    social-engineer-toolkit
    ghidra
    radare2
    gdb
    binwalk
    tcpdump
    netcat-openbsd
    socat
    tor-browser
    exiftool
    mat2
    mpv
  ];
}
