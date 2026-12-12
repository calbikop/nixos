{ lib, ... }:

{
  time.timeZone = lib.mkForce "UTC";
  i18n.defaultLocale = lib.mkForce "en_US.UTF-8";

  networking.hostName = lib.mkForce "host";

  services.journald.storage = "volatile";

  boot.kernelParams = [
    "slab_nomerge"
    "init_on_alloc=1"
    "init_on_free=1"
    "page_alloc.shuffle=1"
    "randomize_kstack_offset=on"
    "vsyscall=none"
    "debugfs=off"
    "audit=0"
  ];

  boot.extraModprobeConfig = ''
    install uvcvideo /bin/false
    install btusb /bin/false
  '';

  hardware.bluetooth.enable = lib.mkForce false;
}
