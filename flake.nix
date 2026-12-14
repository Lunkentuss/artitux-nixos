{
  description = "NixOS module and packages for Artitux (https://github.com/Lumice/artitux)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system} = rec {
        artitux = pkgs.callPackage ./pkgs/artitux.nix { };
        artitux-kmod = pkgs.linuxPackages.callPackage ./pkgs/artitux-kmod.nix { };
        default = artitux;
      };

      overlays.default = final: prev: {
        artitux = final.callPackage ./pkgs/artitux.nix { };
      };

      nixosModules.default = import ./modules/artitux.nix { inherit self; };
      nixosModules.artitux = self.nixosModules.default;

      checks.${system} = {
        # Evaluates a full system with the module enabled, which also builds
        # the kernel module for boot.kernelPackages. Evaluation only; nothing is built.
        module-eval =
          let
            eval = nixpkgs.lib.nixosSystem {
              inherit system;
              modules = [
                self.nixosModules.default
                {
                  programs.artitux.enable = true;
                  boot.loader.grub.enable = false;
                  fileSystems."/" = { device = "none"; fsType = "tmpfs"; };
                  system.stateVersion = "26.05";
                }
              ];
            };
          in
          pkgs.writeText "module-eval" (builtins.unsafeDiscardStringContext eval.config.system.build.toplevel.drvPath);
      };
    };
}
