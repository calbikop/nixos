{ ... }:

{
  systemd.tmpfiles.rules = [
    "d /home/biko/Imágenes 0755 biko users -"
    "L+ /home/biko/Imágenes/Wallpapers - - - - /home/biko/Pictures/Wallpapers"
  ];
}
