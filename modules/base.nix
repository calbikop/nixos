{ config, lib, pkgs, flakeIn, ... }:

{
  imports = [
    ../hardware-configuration.nix
    ./fs.nix
    flakeIn.lanzaboote.nixosModules.lanzaboote
  ];

  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = false;
  boot.loader.timeout = 5;
  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
    configurationLimit = 2;
  };

  boot.initrd.compressor = "zstd";
  boot.initrd.compressorArgs = [ "-19" "-T0" ];
  boot.kernelPackages = pkgs.linuxPackages;

  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "biko" ];
    max-jobs = "auto";
    cores = 0;
    log-lines = 0;
    warn-dirty = false;
    auto-optimise-store = true;
    substituters = [ "https://cache.nixos.org" "https://cuda-maintainers.cachix.org" ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "cuda-maintainers.cachix.org-1:0dq3bujKpuEPMCX6U4WylrUDZ9JyUG0VpVZa7CNfq5E="
    ];
  };
  nix.gc = {
    automatic = lib.mkDefault true;
    dates = "weekly";
    randomizedDelaySec = "1h";
    options = "--delete-older-than 14d";
  };

  documentation.nixos.enable = false;

  time.timeZone = lib.mkDefault "Europe/Madrid";
  i18n.defaultLocale = lib.mkDefault "es_ES.UTF-8";
  console.keyMap = "es";

  networking.firewall.enable = true;

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;
  services.fstrim.enable = true;

  users.users.biko = {
    isNormalUser = true;
    description = "Biko Flacón Martínez";
    createHome = true;
    extraGroups = [ "networkmanager" "wheel" "video" "input" ];
  };

  programs.git = {
    enable = true;
    config = {
      color.ui = "auto";
      init.defaultBranch = "main";
      pull.rebase = true;
      core.editor = "nvim";
    };
  };

  environment.systemPackages = with pkgs; [
    fastfetch
    btop
    htop
    pciutils
    usbutils
    lm_sensors
    smartmontools
    nvme-cli
    tree
    ripgrep
    fd
    bat
    jq
    curl
    wget
    fzf
    eza
    zoxide
    git
    unzip
    p7zip
    neovim
  ];

  system.stateVersion = "26.05";
}
