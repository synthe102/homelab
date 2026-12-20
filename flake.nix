{
  description = "Homelab development environment";

  inputs = {
    # Pinned to the rev previously locked in devenv.lock to keep package versions identical.
    nixpkgs.url = "github:NixOS/nixpkgs/b86751bc4085f48661017fa226dee99fab6c651b";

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
