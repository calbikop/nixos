{ config, lib, pkgs, ... }:

{
  imports = [
    ../modules/base.nix
    ../modules/gpu.nix
    ../modules/desktop.nix
    ../modules/privacy.nix
    ../modules/lockdown.nix
  ];

  my.home.subvol = "@home-testing";

  networking.networkmanager.enable = lib.mkForce false;
  networking.wireless.enable = lib.mkForce false;
  networking.useDHCP = lib.mkForce false;
  services.resolved.enable = lib.mkForce false;
  services.tor.enable = lib.mkForce false;

  boot.extraModprobeConfig = ''
    install iwlwifi /bin/false
    install iwlmvm /bin/false
    install r8169 /bin/false
    install cfg80211 /bin/false
    install usbnet /bin/false
    install cdc_ether /bin/false
    install cdc_ncm /bin/false
    install rndis_host /bin/false
  '';

  virtualisation.virtualbox.host = {
    enable = true;
    enableExtensionPack = false;
  };
  users.users.biko.extraGroups = [ "vboxusers" ];

  environment.systemPackages = with pkgs; [
    bubblewrap
    firejail
    ghidra
    radare2
    gdb
    strace
    ltrace
    binwalk
    yara
    file
    xxd
    mpv
  ];
}
