{ appimageTools, fetchurl, makeDesktopItem, symlinkJoin }:

let
  pname = "limusic";
  version = "1.5.0";

  src = fetchurl {
    url = "https://github.com/SimoHypers/limusic/releases/download/v${version}/limusic_${version}_amd64.AppImage";
    hash = "sha256-RutvHVnzA6bzR9mCs/8pHlctHFvbxXEYXGjp0tIlXtQ=";
  };

  app = appimageTools.wrapType2 {
    inherit pname version src;
    extraPkgs = pkgs: [ pkgs.mpv ];
  };

  desktop = makeDesktopItem {
    name = "limusic";
    desktopName = "Limusic";
    exec = "limusic";
    categories = [ "Audio" "Music" "Player" ];
  };
in
symlinkJoin {
  name = "${pname}-${version}";
  paths = [ app desktop ];
  meta.mainProgram = "limusic";
}
