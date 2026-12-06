{
  description = "NixOS configuration for all machines";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Hardware configurations
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    # Track upstream; flake.lock pins the exact revision until explicitly updated.
    # No nixpkgs.follows on purpose: overriding it changes the derivation hash
    # and breaks devenv's binary cache (same rationale as noctalia below).
    devenv.url = "github:cachix/devenv";

    # Community packaging of Anthropic's native releases, updated independently.
    claude-code.url = "github:sadjow/claude-code-nix";

    # Community Nix packaging of Anthropic's official Linux desktop release.
    claude-desktop = {
      url = "github:poeck/claude-desktop-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Official packaging of Herdr's prebuilt releases; retain upstream inputs for cache hits.
    herdr.url = "github:herdrdev/herdr-nix";

    # Official packaging of the prebuilt Rex server and CLI.
    rex.url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";

    # Window manager / shell tools
    # swww = {
    #   url = "github:LGFae/swww";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # # Astal libraries (includes niri support not in nixpkgs yet)
    # astal = {
    #   url = "github:aylur/astal";
    #  inputs.nixpkgs.follows = "nixpkgs";
    # };

    # # Astal Niri support (from community fork)
    # astal-niri = {
    #   url = "github:sameoldlab/astal/feat/niri";
    #  inputs.nixpkgs.follows = "nixpkgs";
    # };

    # # AGS v3.0.0 for delta-shell
    # ags = {
    #   url = "github:aylur/ags";
    #  inputs.nixpkgs.follows = "nixpkgs";
    # };

    # # Delta shell source (not a flake)
    # delta-shell = {
    #   url = "github:Sinomor/delta-shell";
    #  flake = false;
    # };

    # Noctalia shell for niri (v5, cachix branch for pre-built binaries)
    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
      # no nixpkgs.follows — overriding inputs changes derivation hash, breaking cache
    };

    luciole.url = "github:noctalia-dev/luciole";

    # Matugen - Material You color generation tool
    matugen = {
      url = "github:InioX/matugen";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # LK Systems custom Home Assistant integration (LK Arc / MyLK cloud)
    lksystems = {
      url = "github:angoyd/ha-lksystems?ref=v0.2.1-alpha";
      flake = false;
    };

    # Ghostty terminal (commented out like in framework flake)
    #ghostty.url = "github:ghostty-org/ghostty";
  };

  outputs = { self, nixpkgs, nixos-hardware, noctalia, matugen, ... }@inputs:
    let
      system = "x86_64-linux";
    in
    {
      # NixOS configurations
      nixosConfigurations = {

        # Framework laptop configuration
        framework = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            # Apply overlays properly via nixpkgs module
            {
              nixpkgs.hostPlatform = "x86_64-linux";
              nixpkgs.config.allowUnfree = true;
            }
            ./machines/framework/configuration.nix
          ];
        };

        # Intel NUC home server configuration
        nuc = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            {
              nixpkgs.hostPlatform = "x86_64-linux";
              nixpkgs.config.allowUnfree = true;
            }
            ./machines/nuc/configuration.nix
          ];
        };

      };
    };
}
