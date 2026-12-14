# Artitux.so (the LD_PRELOAD runtime) plus the `artitux` launcher.
#
# The launcher is not rewritten here: it is cut out of upstream's install.sh at
# build time, so it stays identical to what `install.sh` would generate, with
# only the store paths and tool lookups adjusted for NixOS.
{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  patchelf,
  coreutils,
  gnused,
  gnugrep,
  gawk,
  runtimeShell,
}:
let
  source = import ./source.nix { inherit fetchFromGitHub; };
  toolPath = lib.makeBinPath [
    coreutils
    gnused
    gnugrep
  ];
in
rustPlatform.buildRustPackage {
  pname = "artitux";
  inherit (source) version src;

  cargoHash = "sha256-OaH7uEolqkC9IB+jUlQEEtT6gz5mh5G7kqL4HE5SbeA=";

  nativeBuildInputs = [
    patchelf
    gawk
  ];

  # The library is built by upstream's xtask (static archive + version script +
  # hardening flags + ELF verification), not by plain `cargo build`.
  buildPhase = ''
    runHook preBuild
    cargo xtask build --output "$PWD/Artitux.so"
    runHook postBuild
  '';

  doCheck = false; # upstream's tests poke at /proc and the host CPU

  installPhase = ''
    runHook preInstall

    # The library is preloaded into games that may run inside the Steam Linux
    # Runtime container with a different libc. It must resolve libc from the
    # host process, never from a store RPATH.
    patchelf --remove-rpath Artitux.so
    if [ -n "$(patchelf --print-rpath Artitux.so)" ]; then
      echo "Artitux.so still has an RPATH" >&2; exit 1
    fi

    install -Dm644 Artitux.so $out/lib/Artitux.so
    lib=$out/lib/Artitux.so
    digest=$(sha256sum < "$lib"); digest=''${digest%% *}

    body=$(awk '
      /printf "digest=/ { seen = 1; next }
      seen && /^    cat <<.EOF.$/ { inbody = 1; next }
      inbody && /^EOF$/ { exit }
      inbody { print }
    ' install.sh)
    if [ -z "$body" ]; then
      echo "could not extract the launcher from install.sh" >&2; exit 1
    fi

    mkdir -p $out/bin
    {
      echo '#!${runtimeShell}'
      echo 'set -eu'
      echo 'set -f'
      echo
      # Tools the launcher needs, without leaking this PATH into the game.
      echo 'artitux_orig_path=''${PATH-__unset__}'
      echo 'PATH="${toolPath}''${PATH:+:$PATH}"'
      echo "lib='$lib'"
      echo "version='v${source.version}'"
      echo "digest='$digest'"
      printf '%s\n' "$body"
    } > $out/bin/artitux

    # NixOS has no /bin/true; the final exec must restore the caller's PATH.
    substituteInPlace $out/bin/artitux \
      --replace-fail '/bin/true' '${coreutils}/bin/true' \
      --replace-fail $'export LD_PRELOAD="$lib${"$"}{filtered:+:$filtered}"\nexec "$@"' \
        $'export LD_PRELOAD="$lib${"$"}{filtered:+:$filtered}"\nif [ "$artitux_orig_path" = __unset__ ]; then unset PATH; else PATH=$artitux_orig_path; export PATH; fi\nexec "$@"'
    chmod 0755 $out/bin/artitux

    runHook postInstall
  '';

  meta = {
    description = "LD_PRELOAD runtime that lets Artifact-protected games run under stock Wine and Proton";
    homepage = "https://github.com/Lumice/artitux";
    license = lib.licenses.agpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "artitux";
  };
}
