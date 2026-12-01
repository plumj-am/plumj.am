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
    crane.url = "github:ipetkov/crane";
    fenix.url = "github:nix-community/fenix";
    advisory-db = {
      url = "github:rustsec/advisory-db";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      crane,
      advisory-db,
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
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.modules) mkDefault;
      inherit (lib.sources) sourceFilesBySuffices;

      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];

      mkApp = drv: {
        type = "app";
        program = "${drv}/bin/${drv.pname or drv.name}";
      };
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

          craneLib = (crane.mkLib pkgs).overrideToolchain rustToolchain;

          src = craneLib.cleanCargoSource ./.;

          commonArgs = {
            inherit src;
            strictDeps = true;
          };

          cargoArtifacts = craneLib.buildDepsOnly (
            commonArgs
            // {
              cargoExtraArgs = "--package libs --package nerd";
            }
          );

          # `TAILWIND_CLI` keeps the Tailwind build offline.
          frontendEnv = {
            nativeBuildInputs = singleton pkgs.tailwindcss_4;
            TAILWIND_CLI = getExe pkgs.tailwindcss_4;
          };

          fileSetForCrate =
            crate:
            lib.fileset.toSource {
              root = ./.;
              fileset = lib.fileset.unions [
                ./Cargo.toml
                ./Cargo.lock
                (craneLib.fileset.commonCargoSources ./libs)
                (craneLib.fileset.commonCargoSources ./nerd)
                ./nerd/input.css
                ./nerd/assets
              ];
            };

          # A Topcoat server: a native binary plus the static files it serves.
          topcoatApp =
            { pname }:
            craneLib.buildPackage (
              commonArgs
              // frontendEnv
              // {
                inherit cargoArtifacts;
                inherit (craneLib.crateNameFromCargoToml { inherit src; }) version;
                inherit pname;

                cargoExtraArgs = "--package ${pname}";
                src = fileSetForCrate (./. + "/${pname}");
                doCheck = false;

                # The server serves these from `$out/share/${pname}/assets`,
                # which the deployment points its `*_ASSETS_DIR` at.
                postInstall = ''
                  mkdir --parents $out/share/${pname}
                  cp --recursive --no-preserve=mode ${./. + "/${pname}/assets"} $out/share/${pname}/assets
                '';
              }
            );

          libs = craneLib.buildPackage (
            commonArgs
            // {
              inherit cargoArtifacts;
              inherit (craneLib.crateNameFromCargoToml { inherit src; }) version;
              pname = "libs";

              cargoExtraArgs = "--package libs";
              src = fileSetForCrate ./libs;
              doCheck = false;
            }
          );

          # The normal site is plain HTML and CSS. The blog pages are generated
          # from the Markdown posts, then Tailwind renders the stylesheet
          # against every page.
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

          nerd = topcoatApp { pname = "nerd"; };
        in
        {
          checks = mapAttrs' (name: value: nameValuePair "package-${name}" value) self.packages.${system} // {
            rust-clippy = craneLib.cargoClippy (
              commonArgs
              // frontendEnv
              // {
                inherit cargoArtifacts;

                src = fileSetForCrate ./.;

                cargoClippyExtraArgs = "--all-targets -- --deny warnings";
              }
            );

            rust-doc = craneLib.cargoDoc (
              commonArgs
              // frontendEnv
              // {
                inherit cargoArtifacts;

                src = fileSetForCrate ./.;

                env.RUSTDOCFLAGS = "--deny warnings";
              }
            );

            rust-fmt = craneLib.cargoFmt {
              inherit src;

              rustFmtExtraArgs = "--config-path ${./.rustfmt.toml}";
            };

            toml-fmt = craneLib.taploFmt {
              src = sourceFilesBySuffices src [ ".toml" ];

              taploExtraArgs = "--config ${./.taplo.toml}";
            };

            rust-audit = craneLib.cargoAudit {
              inherit src advisory-db;
            };
          };

          packages = {
            inherit libs normal nerd;
            default = normal;
          };

          apps = {
            libs = mkApp libs;
            nerd = mkApp nerd;
          };

          devShells.default = craneLib.devShell {
            checks = self.checks.${system};

            buildInputs = [
              (pkgs.callPackage ./nix/packages/topcoat-cli.nix { })

              pkgs.tailwindcss_4
              pkgs.nushell
              pkgs.cmark-gfm
            ];

            TAILWIND_CLI = getExe pkgs.tailwindcss_4;
          };
        };

      outputsBySystem = genAttrs systems outputsForSystem;
    in
    {
      checks = mapAttrs (_: outputs: outputs.checks) outputsBySystem;
      packages = mapAttrs (_: outputs: outputs.packages) outputsBySystem;
      apps = mapAttrs (_: outputs: outputs.apps) outputsBySystem;
      devShells = mapAttrs (_: outputs: outputs.devShells) outputsBySystem;
    }
    // {
      # Runs the Topcoat site as a hardened systemd service. The static
      # `normal` site is served directly by Ferron instead:
      #
      #   services.plumjam-website.sites.nerd.enable = true;
      nixosModules.default =
        {
          lib,
          pkgs,
          ...
        }:
        {
          imports = singleton ./nix/modules/plumjam-website.nix;

          services.plumjam-website.sites = {
            nerd = {
              package = mkDefault self.packages.${pkgs.system}.nerd;
              port = mkDefault 3001;
            };
          };
        };
    };
}
