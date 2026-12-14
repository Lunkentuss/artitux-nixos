# artitux-nixos

NixOS packaging and module for [Artitux](https://github.com/Lumice/artitux)
(v1.1.8), an `LD_PRELOAD` runtime for Artifact-protected games under stock
Wine/Proton. Only `x86_64-linux` is supported.

## Usage

```nix
{
  inputs.artitux.url = "github:Lunkentuss/artitux-nixos";

  outputs = { nixpkgs, artitux, ... }: {
    nixosConfigurations.host = nixpkgs.lib.nixosSystem {
      modules = [
        artitux.nixosModules.default
        { programs.artitux.enable = true; }
      ];
    };
  };
}
```

Then check the system and set the Steam launch option:

```sh
artitux --check
/run/current-system/sw/bin/artitux %command%
```

## Options

- `programs.artitux.enable`
- `programs.artitux.package`: library plus `artitux` launcher.
- `programs.artitux.kernelModule.enable` (default `true`): builds and loads
  `artitux_kmod` for per-process UMIP and XCR0 (VBS 2.0). Disable it if you
  use `boot.kernelParams = [ "clearcpuid=514" ]` instead.
- `programs.artitux.kernelModule.umipGlobal` (default `false`).

## What differs from upstream's installer

- `Artitux.so` is built from source with upstream's `cargo xtask build`, and
  has its RPATH removed so it uses the host process's libc.
- The launcher is extracted from upstream's `install.sh` at build time, with
  store paths substituted and `PATH` restored before the game starts.
- `artitux --sysroot` needs Arch's `pacman`, so it does not work on NixOS.
- The `cpuid_fault_emulation` module (AMD AM4 and Steam Deck) is not packaged.
- Untested with real games. Whether the Steam Linux Runtime container can see
  `/nix/store` paths for `LD_PRELOAD` is something to confirm on your setup.

## Updating

Edit `version` and `hash` in `pkgs/source.nix`, then fix `cargoHash` in
`pkgs/artitux.nix`.
