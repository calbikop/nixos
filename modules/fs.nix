{ config, lib, ... }:

let
  cfg = config.my.home;

  btrfs = subvol: extra: {
    device = "/dev/disk/by-label/nixos";
    fsType = "btrfs";
    options = [ "subvol=${subvol}" "noatime" "ssd" "discard=async" "space_cache=v2" ] ++ extra;
  };

  zstd = [ "compress=zstd:1" ];
in
{
  options.my.home = {
    subvol = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
    };
    tmpfsSize = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
    };
    export = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };
    models = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };
  };

  config.fileSystems = lib.mkMerge [
    {
      "/" = btrfs "@" zstd;
      "/nix" = btrfs "@nix" zstd;
      "/boot" = {
        device = "/dev/disk/by-uuid/4789-6AA2";
        fsType = "vfat";
        options = [ "fmask=0077" "dmask=0077" "noatime" ];
      };
    }
    (lib.mkIf (cfg.subvol != null) {
      "/home" = btrfs cfg.subvol zstd;
    })
    (lib.mkIf (cfg.tmpfsSize != null) {
      "/home" = {
        device = "tmpfs";
        fsType = "tmpfs";
        neededForBoot = true;
        options = [ "size=${cfg.tmpfsSize}" "mode=0755" "noatime" ];
      };
    })
    (lib.mkIf cfg.export {
      "/export" = btrfs "@export" zstd;
    })
    (lib.mkIf cfg.models {
      "/srv/models" = btrfs "@models" [ "compress=no" ];
    })
  ];

  config.systemd.tmpfiles.rules =
    lib.optional cfg.export "d /export 0700 biko users -"
    ++ lib.optional cfg.models "d /srv/models 0755 biko users -";
}
