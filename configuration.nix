{ ... }:

let
  mode = file: {
    inheritParentConfig = false;
    configuration.imports = [ file ];
  };
in
{
  imports = [ ./modes/main.nix ];

  specialisation = {
    school = mode ./modes/school.nix;
    osint = mode ./modes/osint.nix;
    opsec = mode ./modes/opsec.nix;
    testing = mode ./modes/testing.nix;
    ia = mode ./modes/ia.nix;
  };
}
