{ config, lib, pkgs, ... }:

let
  snoop = pkgs.callPackage ../pkgs/snoop.nix { };
in
{
  imports = [
    ../modules/base.nix
    ../modules/gpu.nix
    ../modules/desktop.nix
    ../modules/audio.nix
    ../modules/privacy.nix
    ../modules/lockdown.nix
  ];

  networking.networkmanager.enable = true;

  my.home = {
    tmpfsSize = "5G";
    export = true;
  };

  environment.systemPackages = with pkgs; [
    spiderfoot
    maigret
    sherlock
    snoop
    holehe
    theharvester
    recon-ng
    phoneinfoga
    amass
    subfinder
    whatweb
    dnsrecon
    whois
    dnsutils
    exiftool
    mat2
    metadata-cleaner
    librewolf
    tor-browser
    torsocks
    mpv
    zathura
  ];
}
