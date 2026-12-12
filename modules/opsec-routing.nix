{ config, lib, pkgs, ... }:

let
  cfg = config.opsec;
  sudo = "/run/wrappers/bin/sudo";

  opsecRun = pkgs.writeShellScriptBin "opsec-run" ''
    set -eu
    route="''${1:-}"
    [ "$#" -ge 2 ] || { echo "uso: opsec-run direct|tor|vpn comando..." >&2; exit 2; }
    shift
    case "$route" in
      direct)
        exec "$@"
        ;;
      tor)
        exec ${pkgs.torsocks}/bin/torsocks "$@"
        ;;
      vpn)
        exec ${sudo} ${pkgs.iproute2}/bin/ip netns exec vpn \
          ${pkgs.util-linux}/bin/runuser -u "$USER" -- ${pkgs.coreutils}/bin/env \
          "XDG_RUNTIME_DIR=''${XDG_RUNTIME_DIR:-}" \
          "WAYLAND_DISPLAY=''${WAYLAND_DISPLAY:-}" \
          "DISPLAY=''${DISPLAY:-}" \
          "DBUS_SESSION_BUS_ADDRESS=''${DBUS_SESSION_BUS_ADDRESS:-}" \
          "$@"
        ;;
      *)
        echo "ruta desconocida: $route" >&2
        exit 2
        ;;
    esac
  '';

  wrap = r: lib.hiPrio (pkgs.writeShellScriptBin r.bin ''
    exec ${opsecRun}/bin/opsec-run ${r.via} ${lib.getExe' r.package r.bin} "$@"
  '');
in
{
  options.opsec.routes = lib.mkOption {
    type = lib.types.listOf (lib.types.submodule {
      options = {
        bin = lib.mkOption { type = lib.types.str; };
        package = lib.mkOption { type = lib.types.package; };
        via = lib.mkOption { type = lib.types.enum [ "direct" "tor" "vpn" ]; };
      };
    });
    default = [ ];
  };

  config = {
    services.tor = {
      enable = true;
      client.enable = true;
    };

    environment.etc."netns/vpn/resolv.conf".text = ''
      nameserver 10.2.0.1
    '';

    systemd.services.opsec-vpn = {
      description = "ProtonVPN (WireGuard) en el namespace vpn";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      unitConfig.ConditionPathExists = "/etc/opsec/proton.conf";
      path = [ pkgs.iproute2 pkgs.wireguard-tools pkgs.coreutils pkgs.gnused pkgs.gnugrep pkgs.bash ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        conf=/etc/opsec/proton.conf
        addr=$(sed -n 's/^Address *= *//p' "$conf" | head -1 | cut -d, -f1 | tr -d ' ')
        ip netns del vpn 2>/dev/null || true
        ip netns add vpn
        ip link add wg-proton type wireguard
        ip link set wg-proton netns vpn
        ip netns exec vpn wg setconf wg-proton <(wg-quick strip "$conf")
        ip -n vpn addr add "$addr" dev wg-proton
        ip -n vpn link set lo up
        ip -n vpn link set wg-proton up
        ip -n vpn route add default dev wg-proton
      '';
      postStop = ''
        ip netns del vpn 2>/dev/null || true
      '';
    };

    environment.systemPackages =
      [ opsecRun pkgs.torsocks pkgs.proxychains-ng pkgs.wireguard-tools ]
      ++ map (r: r.package) cfg.routes
      ++ map wrap cfg.routes;
  };
}
