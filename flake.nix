{
  description = "Homelab development environment";

  inputs = {
    # Resolved through the flake registry. At lock time nix follows the global
    # registry entry (channels.nixos.org/nixpkgs-unstable); run `nix flake update nixpkgs`
    # to pick up a new rev. (Interactive commands like `nix shell nixpkgs#...` resolve
    # through the system registry to the system flake's locked rev instead.)
    nixpkgs.url = "flake:nixpkgs";

    git-hooks = {
      url = "github:cachix/git-hooks.nix/580633fa3fe5fc0379905986543fd7495481913d";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      git-hooks,
      ...
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      pkgsFor = system: import nixpkgs { inherit system; config.allowUnfree = true; };
    in
    {
      checks = forAllSystems (system: {
        pre-commit-check = git-hooks.lib.${system}.run {
          src = ./.;
          hooks = {
            yamlfmt = {
              enable = true;
              settings.lint-only = false;
            };
          };
        };
      });

      devShells = forAllSystems (system: {
        default =
          let
            pkgs = pkgsFor system;
          in
          pkgs.mkShell {
            packages = with pkgs; [
              git
              talosctl
              just
              k9s
              cilium-cli
              dnsutils # dig
              argocd
              bws
              gettext # envsubst
              velero
              kopia
              kind
              vcluster
              opentofu
              uv
              yamlfmt # pre-commit hook tool, also run by the hook itself
            ];

            COLORTERM = "truecolor";

            shellHook = ''
              ${self.checks.${system}.pre-commit-check.shellHook}
            '';
          };
      });
    };
}
