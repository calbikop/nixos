# Managed by ryoku-install.
{ ... }:

{
  programs.ryoku.enable = true;
  programs.ryoku.updateFlake = "/etc/nixos";
  programs.ryoku.updateInput = "ryoku";
  programs.ryoku.shell = "fish";
}
