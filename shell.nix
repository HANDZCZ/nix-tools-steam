{
  pkgs ? import <nixpkgs> {},
  use-bwrap ? false
}:

let
  lib = pkgs.lib;
  packages = builtins.attrValues (import ./packages.nix { inherit pkgs; }).apps;
in pkgs.mkShell {
  packages = with pkgs; []
    ++ lib.optionals use-bwrap [ pkgs.bubblewrap pkgs.fuse-overlayfs pkgs.fuse ]
    ++ packages;

  shellHook = lib.optionalString use-bwrap /* bash */ ''
    WORKDIR="$(pwd)/bwrap-workdir";
    HOME_MOUNTPOINT="/tmp/nix-tools-steam/home-mount"
    mkdir -p $WORKDIR/{home,bwrap-tmp,work}
    mkdir -p $WORKDIR/bwrap-tmp/home
    mkdir -p "$HOME_MOUNTPOINT"

    echo "Setting up home overlay"
    fuse-overlayfs -o lowerdir=/home,upperdir="$WORKDIR/home",workdir="$WORKDIR/bwrap-tmp/home" "$HOME_MOUNTPOINT"
    trap "fusermount3 -u $HOME_MOUNTPOINT" EXIT INT TERM

    echo "Entering bubblewrap!"

    cd "$WORKDIR/work"
    bwrap --ro-bind / / \
      --bind "$HOME_MOUNTPOINT" /home \
      --bind "$WORKDIR/work" "$WORKDIR/work" \
      --dev /dev \
      --unshare-uts \
      --hostname bubblewrap \
      ${lib.getExe pkgs.bash}
    exit 0
  '';
}

