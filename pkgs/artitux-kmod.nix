# Optional kernel module: per-process XCR0 = 0x7 (VBS 2.0) and UMIP handling.
{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
}:
let
  source = import ./source.nix { inherit fetchFromGitHub; };
in
stdenv.mkDerivation {
  pname = "artitux-kmod";
  version = "${source.version}-${kernel.modDirVersion}";
  inherit (source) src;

  sourceRoot = "source/kmod";

  hardeningDisable = [ "pic" ];
  nativeBuildInputs = kernel.moduleBuildDependencies;

  makeFlags = kernelModuleMakeFlags ++ [
    "KDIR=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
    "KREL=${kernel.modDirVersion}"
  ];
  buildFlags = [ "all" ];

  # Upstream's Makefile has no install target. Go through kbuild so the
  # per-module certificate (.ko.cer) is installed next to the .ko, which
  # nixpkgs' module aggregator requires.
  installPhase = ''
    runHook preInstall
    make "''${makeFlags[@]}" -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
      M=$PWD INSTALL_MOD_PATH=$out modules_install
    runHook postInstall
  '';

  meta = {
    description = "Per-process XCR0 and UMIP kernel module for Artitux";
    homepage = "https://github.com/Lumice/artitux/tree/main/kmod";
    license = lib.licenses.gpl2Only;
    platforms = [ "x86_64-linux" ];
    broken = kernel.kernelOlder "5.10";
  };
}
