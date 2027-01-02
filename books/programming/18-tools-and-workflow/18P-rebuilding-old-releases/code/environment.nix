let
  pkgs = import (builtins.fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/50ab793786d9de88ee30ec4e4c24fb4236fc2674.tar.gz";
  }) { system = "x86_64-linux"; };
in pkgs.mkShell {
  packages = with pkgs; [ gcc gnumake gnutar gzip xz coreutils findutils diffutils gnugrep gnused gawk binutils perl ];
}
