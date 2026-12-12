{ config, lib, pkgs, flakeIn, ... }:

let
  limusic = pkgs.callPackage ../pkgs/limusic.nix { };
  serein = flakeIn.serein.packages.${pkgs.stdenv.hostPlatform.system}.serein;

  discordRoute = pkgs.writeShellScript "biko-discord-route" ''
    set -uo pipefail
    export LC_ALL=C
    HW="alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Headphones__sink"
    route() {
      pactl -f json list sink-inputs 2>/dev/null |
        jq -r '.[]
          | select(((.properties["application.name"] // "") | ascii_downcase | contains("serein")))
          | .index' 2>/dev/null |
        while read -r idx; do
          [ -n "$idx" ] && pactl move-sink-input "$idx" "$HW" 2>/dev/null || true
        done
    }
    route
    pactl subscribe 2>/dev/null | while read -r event; do
      case "$event" in
        *"'new' on sink-input"*)
          route
          ( sleep 2; route ) &
          ;;
      esac
    done
  '';
in
{
  imports = [
    ../modules/base.nix
    ../modules/gpu.nix
    ../modules/desktop.nix
    ../modules/audio.nix
    ../modules/perf.nix
    ../modules/wallpapers.nix
  ];

  networking.hostName = "nixos";
  networking.networkmanager.enable = true;

  my.home.subvol = "@home-main";

  boot.plymouth.enable = true;
  boot.plymouth.theme = "spinner";
  boot.initrd.kernelModules = [ "i915" "nvidia" "nvidia_drm" "nvidia_modeset" ];

  hardware.bluetooth.enable = true;
  services.printing.enable = true;

  systemd.user.services.biko-discord-route = {
    description = "Aleja el audio de Serein del sumidero del visualizador";
    wantedBy = [ "graphical-session.target" ];
    after = [ "pipewire.service" "wireplumber.service" ];
    path = [ pkgs.pulseaudio pkgs.jq ];
    serviceConfig = {
      Restart = "always";
      RestartSec = 3;
    };
    script = ''
      ${discordRoute}
    '';
  };

  environment.systemPackages = with pkgs; [
    firefox
    limusic
    serein
    foliate
    calibre
    mpv
    renpy
    wineWowPackages.stable
    winetricks
    codeblocks
    gcc
    gdb
    gnumake
    cmake
    clang-tools
    valgrind
    texlive.combined.scheme-medium
    texstudio
    ffmpeg
    yt-dlp
    imagemagick
    github-cli
    git-lfs
    direnv
    helix
    tealdeer
  ];

  programs.firefox.enable = true;
}
