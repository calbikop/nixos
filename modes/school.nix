{ config, lib, pkgs, ... }:

{
  imports = [
    ../modules/base.nix
    ../modules/gpu.nix
    ../modules/desktop.nix
    ../modules/audio.nix
    ../modules/privacy.nix
    ../modules/wallpapers.nix
  ];

  networking.hostName = "school";
  networking.networkmanager.enable = true;

  my.home.subvol = "@home-school";

  boot.plymouth.enable = true;
  boot.plymouth.theme = "spinner";
  boot.initrd.kernelModules = [ "i915" "nvidia" "nvidia_drm" "nvidia_modeset" ];

  hardware.bluetooth.enable = true;
  services.printing.enable = true;

  environment.systemPackages = with pkgs; [
    libreoffice-fresh
    hunspell
    hunspellDicts.es_ES
    hunspellDicts.en_US
    firefox
    foliate
    mpv
    zathura
    xournalpp
    texlive.combined.scheme-small
    gnome-calculator
    gimp
    audacity
    obs-studio
  ];

  programs.firefox.enable = true;
}
