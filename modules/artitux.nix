{ self }:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.artitux;
  kernelPackages = config.boot.kernelPackages;
in
{
  options.programs.artitux = {
    enable = lib.mkEnableOption "Artitux, an LD_PRELOAD runtime for Artifact-protected games under Wine and Proton";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.artitux;
      defaultText = lib.literalExpression "artitux-nixos.packages.\${system}.artitux";
      description = ''
        The Artitux package. The launcher is installed as `artitux` in the
        system profile; use `/run/current-system/sw/bin/artitux %command%` as
        the Steam launch option.
      '';
    };

    kernelModule = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Build and load `artitux_kmod`. It provides per-process UMIP handling
          (needed on Intel 9th gen / AMD Ryzen 3000 and newer, which have UMIP)
          and per-process `XCR0 = 0x7` for VBS 2.0 games, without turning off
          AVX-512 for the rest of the system.

          Disable it if you handle UMIP some other way, for example with
          `clearcpuid=514` on the kernel command line.
        '';
      };

      package = lib.mkOption {
        type = lib.types.package;
        default = kernelPackages.callPackage ../pkgs/artitux-kmod.nix { };
        defaultText = lib.literalExpression "config.boot.kernelPackages.callPackage ./pkgs/artitux-kmod.nix { }";
        description = "The `artitux_kmod` package, built against `boot.kernelPackages`.";
      };

      umipGlobal = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Apply the UMIP `SGDT`/`SIDT` fixup system-wide instead of only for
          processes started through the `artitux` launcher.
        '';
      };
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      assertions = [
        {
          assertion = pkgs.stdenv.hostPlatform.isx86_64 && pkgs.stdenv.hostPlatform.isLinux;
          message = "programs.artitux is only supported on x86_64-linux.";
        }
      ];

      environment.systemPackages = [ cfg.package ];
    }

    (lib.mkIf cfg.kernelModule.enable {
      boot.extraModulePackages = [ cfg.kernelModule.package ];
      boot.kernelModules = [ "artitux_kmod" ];
      boot.extraModprobeConfig = lib.mkIf cfg.kernelModule.umipGlobal ''
        options artitux_kmod umip_global=1
      '';
    })
  ]);
}
