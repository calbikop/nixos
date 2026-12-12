{ config, lib, pkgs, flakeIn, ... }:

{
  imports = [
    flakeIn.ryoku.nixosModules.default
    ../ryoku.nix
  ];

  services.xserver.enable = true;
  services.xserver.xkb = {
    layout = "es";
    model = "pc105";
    variant = "";
    options = "grp:alt_shift_toggle,terminate:ctrl_alt_bksp";
  };

  services.displayManager.sddm.enable = true;
  services.displayManager.defaultSession = "hyprland";
  services.desktopManager.plasma6.enable = false;
  services.displayManager.sddm.wayland = {
    enable = true;
    compositor = "kwin";
  };

  programs.niri.enable = lib.mkForce false;
  services.displayManager.sessionPackages = lib.mkForce [
    config.programs.hyprland.package
  ];

  services.libinput.enable = true;

  environment.etc."systemd/user/xdg-desktop-portal-gnome.service.d/10-ryoku.conf".enable = false;

  services.power-profiles-daemon.enable = lib.mkForce false;

  services.logind.settings.Login = {
    IdleAction = "ignore";
    HandleLidSwitch = "ignore";
    HandleLidSwitchDocked = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchInternalBattery = "ignore";
    HandleSuspendKey = "ignore";
    HandleHibernateKey = "ignore";
    HandlePowerKey = "poweroff";
  };

  systemd.targets = {
    sleep.enable = false;
    suspend.enable = false;
    hibernate.enable = false;
    hybrid-sleep.enable = false;
    suspend-then-hibernate.enable = false;
  };

  systemd.services.biko-blank-internal-panel = {
    description = "Deja el panel interno (eDP-1) apagado";
    wantedBy = [ "multi-user.target" ];
    before = [ "display-manager.service" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      bl=/sys/class/backlight/intel_backlight
      for _ in $(seq 1 100); do
        [ -e "$bl/max_brightness" ] && break
        sleep 0.1
      done
      if [ -w "$bl/max_brightness" ]; then
        echo 1 > "$bl/max_brightness" 2>/dev/null || true
        echo 0 > "$bl/brightness" 2>/dev/null || true
      fi
    '';
  };

  environment.systemPackages = with pkgs; [
    grim
    slurp
    swappy
    papirus-icon-theme
    kdePackages.kdegraphics-thumbnailers
    brightnessctl
    ddcutil
  ];
}
