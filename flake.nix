{
  description = "plumjam's Website Nix Flake";

  nixConfig = {
    builders-use-substitutes = true;
    flake-registry = "";
    show-trace = true;

    experimental-features = [
      "flakes"
      "nix-command"
      "pipe-operators"
    ];

    extra-substituters = [
      "https://nix-community.cachix.org/"
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    fenix.url = "github:nix-community/fenix";
  };

  outputs =
    {
      self,
      nixpkgs,
      fenix,
      ...
    }:
    let
      inherit (nixpkgs) lib;

      inherit (lib.attrsets)
        genAttrs
        mapAttrs
        mapAttrs'
        nameValuePair
        ;
      inherit (lib.fileset) toSource;
      inherit (lib.fixedPoints) fix;
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.modules) mkIf;
      inherit (lib.trivial) importTOML;
      inherit (lib.options) mkEnableOption mkOption;
      inherit (lib.types)
        nullOr
        path
        port
        str
        ;

      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];

      outputsForSystem =
        system:
        let
          pkgs = import nixpkgs { inherit system; };

          # `nixpkgs` provides rustc >= 1.98, which Topcoat requires. rustfmt
          # comes from fenix's nightly because `.rustfmt.toml` uses unstable
          # options that stable rustfmt silently ignores.
          rustToolchain = pkgs.symlinkJoin {
            name = "rust";
            paths = [
              pkgs.rustc
              pkgs.cargo
              pkgs.clippy
              fenix.packages.${system}.latest.rustfmt # Nightly only for rustfmt.
            ];
          };

          cargoManifest = ./nerd/Cargo.toml;
          cargoLockFile = ./nerd/Cargo.lock;

          src = toSource {
            root = ./nerd;
            fileset = ./nerd;
          };

          version = (importTOML cargoManifest).package.version;

          cargoDeps = pkgs.rustPlatform.importCargoLock {
            lockFile = cargoLockFile;
          };

          rustCheck =
            name: extraArgs:
            pkgs.stdenv.mkDerivation (
              {
                inherit
                  src
                  name
                  version
                  cargoDeps
                  TAILWIND_CLI
                  ;

                nativeBuildInputs = [
                  pkgs.rustPlatform.cargoSetupHook
                  rustToolchain
                  pkgs.tailwindcss_4
                ];

                installPhase = ''
                  mkdir --parents $out
                '';
              }
              // extraArgs
            );

          TAILWIND_CLI = getExe pkgs.tailwindcss_4;
        in
        {
          checks = mapAttrs' (name: value: nameValuePair "package-${name}" value) self.packages.${system} // {
            rust-clippy = rustCheck "plumjam-rust-clippy" {
              buildPhase = ''
                cargo clippy --all-targets -- --deny warnings
              '';
            };

            rust-doc = rustCheck "plumjam-rust-doc" {
              buildPhase = ''
                RUSTDOCFLAGS="--deny warnings" cargo doc --no-deps
              '';
            };

            rust-fmt = rustCheck "plumjam-rust-fmt" {
              nativeBuildInputs = singleton rustToolchain;
              buildPhase = ''
                cp ${./.rustfmt.toml} .rustfmt.toml
                cargo fmt --all --check
              '';
            };

            toml-fmt = rustCheck "plumjam-toml-fmt" {
              nativeBuildInputs = singleton pkgs.taplo;
              buildPhase = ''
                cp ${./.taplo.toml} .taplo.toml
                taplo fmt --check --config .taplo.toml Cargo.toml
              '';
            };
          };

          packages = fix (packages: {
            # The normal site is plain HTML and CSS.
            normal =
              pkgs.runCommand "normal-site"
                {
                  nativeBuildInputs = singleton pkgs.cmark-gfm;
                }
                ''
                  mkdir --parents $out/share/normal
                  cp --recursive --no-preserve=mode ${./normal}/. $out/share/normal/
                  cd $out/share/normal
                  ${getExe pkgs.nushell} generate.nu
                  ${getExe pkgs.tailwindcss_4} --input input.css --output generated/tailwind.css --minify
                  rm --recursive input.css generate.nu posts pages partials templates assets fonts fonts.css
                  rm --force tailwind.css
                '';

            nerd = pkgs.rustPlatform.buildRustPackage (
              {
                inherit src version TAILWIND_CLI;
                pname = "nerd";
                doCheck = false;
                cargoLock.lockFile = cargoLockFile;
                nativeBuildInputs = singleton pkgs.tailwindcss_4;
              }
              // {
                # The server serves these from `$out/share/nerd/assets`, which
                # the deployment points its `*_ASSETS_DIR` at.
                postInstall = ''
                  mkdir --parents $out/share/nerd
                  cp --recursive --no-preserve=mode ${./nerd/assets} $out/share/nerd/assets
                '';
              }
            );

            default = packages.normal;
          });

          devShells.default = pkgs.mkShell {
            inherit TAILWIND_CLI;

            packages = [
              rustToolchain
              pkgs.taplo
              pkgs.topcoat-cli

              pkgs.tailwindcss_4
              pkgs.nushell
              pkgs.cmark-gfm
            ];
          };
        };

      outputsBySystem = genAttrs systems outputsForSystem;
    in
    {
      checks = mapAttrs (_: outputs: outputs.checks) outputsBySystem;
      packages = mapAttrs (_: outputs: outputs.packages) outputsBySystem;
      devShells = mapAttrs (_: outputs: outputs.devShells) outputsBySystem;

      # Runs the Topcoat "nerd" site as a systemd service.
      # `services.plumjam-website.enable = true;`
      nixosModules.plumjam-website =
        {
          pkgs,
          config,
          ...
        }:
        let
          cfg = config.services.plumjam-website;

          assetsDir =
            if cfg.assetsDir != null then cfg.assetsDir else "${cfg.package}/share/nerd/assets";
        in
        {
          options.services.plumjam-website = {
            enable = mkEnableOption "the plumjam website";

            package = mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.system}.nerd;
              description = "Package providing the `nerd` server.";
            };

            user = mkOption {
              type = str;
              default = "plumjam-website";
              description = "User the service runs as.";
            };

            group = mkOption {
              type = str;
              default = "plumjam-website";
              description = "Group the service runs as.";
            };

            host = mkOption {
              type = str;
              default = "127.0.0.1";
              description = "Address the server binds to.";
            };

            port = mkOption {
              type = port;
              default = 3001;
              description = "TCP port the server binds to.";
            };

            assetsDir = mkOption {
              type = nullOr path;
              default = null;
              description = ''
                Directory of static files served below `/assets`. Defaults to
                the package's `$out/share/nerd/assets`, and is passed to the service
                as `PLUMJAM_ASSETS_DIR`.
              '';
            };

            stateDir = mkOption {
              type = str;
              default = "/var/lib/plumjam-website";
              description = "Directory for runtime state.";
            };

            environmentFile = mkOption {
              type = nullOr path;
              default = null;
              description = "Systemd EnvironmentFile with the site's secrets.";
            };
          };

          config = mkIf cfg.enable {
            users.users.${cfg.user} = {
              description = "plumjam website service user";
              inherit (cfg) group;
              isSystemUser = true;
            };
            users.groups.${cfg.group} = { };

            systemd.services.plumjam-website = {
              description = "plumjam nerd site";
              wantedBy = singleton "multi-user.target";
              after = singleton "network.target";

              serviceConfig = {
                Type = "simple";
                ExecStart = "${cfg.package}/bin/nerd";
                Restart = "always";
                RestartSec = "5";

                WorkingDirectory = cfg.stateDir;
                Environment = [
                  "PLUMJAM_ASSETS_DIR=${assetsDir}"
                  "HOST=${cfg.host}"
                  "PORT=${toString cfg.port}"
                ];

                NoNewPrivileges = true;
                PrivateTmp = true;
                ProtectSystem = "strict";
                ProtectHome = true;
                ProtectKernelTunables = true;
                ProtectKernelModules = true;
                ProtectControlGroups = true;

                User = cfg.user;
                Group = cfg.group;
              }
              // lib.optionalAttrs (cfg.environmentFile != null) {
                EnvironmentFile = cfg.environmentFile;
              };
            };

            # The site only reads its assets, so the state dir just needs to
            # exist for `WorkingDirectory`.
            systemd.tmpfiles.rules = [
              "d ${cfg.stateDir} 0755 ${cfg.user} ${cfg.group} -"
            ];
          };
        };

      nixosModules.default = self.nixosModules.plumjam-website;
    };
}
