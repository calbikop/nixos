{ config, lib, pkgs, ... }:

let
  sink = "alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Headphones__sink";

  audioTuning = pkgs.writeShellScript "biko-audio-quality" ''
    set -euo pipefail
    AMIXER=${pkgs.alsa-utils}/bin/amixer
    CARD=1
    for _ in $(seq 1 30); do
      [ -e "/dev/snd/controlC''${CARD}" ] && break
      sleep 0.2
    done
    $AMIXER -q -c "$CARD" sset Headphone 90% unmute || true
    $AMIXER -q -c "$CARD" sset Headphone immute || true
    $AMIXER -q -c "$CARD" sset 'PGA1.0 1 Master' 0% || true
    $AMIXER -q -c "$CARD" sset 'PGA30.0 30' 0% || true
    $AMIXER -q -c "$CARD" sset 'PGA31.0 31' 0% || true
    $AMIXER -q -c "$CARD" sset 'Mic Boost' 2 unmute || true
    $AMIXER -q -c "$CARD" sset Capture 42 unmute || true
    $AMIXER -q -c "$CARD" sset 'PGA2.0 2 Master' 0% || true
    $AMIXER -q -c "$CARD" sset Dmic0 70 || true
    $AMIXER -q -c "$CARD" sset 'Auto-Mute Mode' Enabled || true
  '';

  pipewireDefaults = pkgs.writeShellScript "biko-audio-defaults" ''
    set -uo pipefail
    for _ in $(seq 1 120); do
      wpctl status >/dev/null 2>&1 && break
      sleep 0.5
    done
    pick() {
      wpctl status 2>/dev/null | awk -v sect_want="$1" -v want="$2" -v avoid="$3" '
        /Sinks:/   { sect = "sink";   next }
        /Sources:/ { sect = "source"; next }
        /^Video/   { sect = "";       next }
        sect != sect_want { next }
        match($0, /[0-9]+\./) {
          id = substr($0, RSTART, RLENGTH - 1)
          if (index($0, want) > 0 && (avoid == "" || index($0, avoid) == 0)) {
            print id
            exit
          }
        }'
    }
    hp="$(pick sink Headphones)"
    mic="$(pick source 'Stereo Microphone' Digital)"
    dmic="$(pick source 'Digital Microphone' none)"
    if ! pactl set-default-sink ryoku_visualizer 2>/dev/null; then
      if [ -n "''${hp:-}" ]; then
        wpctl set-default "$hp"
      fi
    fi
    if [ -n "''${mic:-}" ]; then
      wpctl set-default "$mic"
    elif [ -n "''${dmic:-}" ]; then
      wpctl set-default "$dmic"
    fi
    exit 0
  '';
in
{
  security.rtkit.enable = true;
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.pipewire.extraConfig.pipewire = {
    "50-biko-calidad-audio" = {
      "context.properties" = {
        "audio.rate" = 48000;
        "audio.mono" = false;
        "audio.allowed-rates" = [ 44100 48000 88200 96000 192000 ];
      };
    };

    "60-ryoku-visualizer" = {
      "context.modules" = [
        {
          name = "libpipewire-module-loopback";
          args = {
            "node.description" = "Ryoku Visualizer";
            "capture.props" = {
              "node.name" = "ryoku_visualizer";
              "media.class" = "Audio/Sink";
              "audio.position" = [ "FL" "FR" ];
            };
            "playback.props" = {
              "node.name" = "ryoku_visualizer.out";
              "audio.position" = [ "FL" "FR" ];
              "target.object" = sink;
              "node.dont-reconnect" = true;
              "stream.dont-remix" = true;
              "node.passive" = true;
            };
          };
        }
      ];
    };
  };

  boot.kernelModules = [ "snd_hda_intel" "snd_hda_codec_realtek" ];

  environment.systemPackages = with pkgs; [
    alsa-utils
    wireplumber
    libpulseaudio
    pavucontrol
    easyeffects
  ];

  systemd.services.biko-audio-quality = {
    description = "ALC256: ganancias de microfono y jack";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" "alsa-restore.service" "sound.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${audioTuning}
    '';
  };

  systemd.user.services.biko-audio-gain = {
    description = "ALC256: reaplica las ganancias tras WirePlumber";
    wantedBy = [ "graphical-session.target" ];
    after = [ "pipewire.service" "wireplumber.service" ];
    path = [ pkgs.alsa-utils ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${audioTuning}
    '';
  };

  systemd.user.services.biko-audio-defaults = {
    description = "Auriculares y microfono del jack por defecto";
    wantedBy = [ "graphical-session.target" ];
    after = [ "pipewire.service" "wireplumber.service" ];
    path = [ pkgs.wireplumber pkgs.gawk pkgs.pulseaudio ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${pipewireDefaults}
    '';
  };
}
