{
  description = "Antsloppic: the sovereign cloud for everything (a satirical static site)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: {
        # The built site: `nix build` -> ./result/index.html
        default = pkgs.stdenvNoCC.mkDerivation {
          pname = "antsloppic";
          version = "0-unstable";
          src = pkgs.lib.fileset.toSource {
            root = ./.;
            fileset = pkgs.lib.fileset.unions [ ./src ./tools ];
          };
          nativeBuildInputs = [ pkgs.perl ];
          meta = {
            description = "Antsloppic, a satirical sovereign-cloud website";
            homepage = "https://antsloppic.com";
            license = pkgs.lib.licenses.gpl3Only;
          };
          # The build also runs the link / rickroll / spelling checks and fails on any.
          buildPhase = ''
            runHook preBuild
            perl tools/build.pl
            runHook postBuild
          '';
          installPhase = ''
            runHook preInstall
            cp -r dist $out
            runHook postInstall
          '';
        };
      });

      apps = forAllSystems (pkgs:
        let
          serve = pkgs.writeShellApplication {
            name = "antsloppic-serve";
            runtimeInputs = [ pkgs.python3 ];
            text = ''
              port="''${1:-8000}"
              echo "Antsloppic on http://localhost:$port (Ctrl-C to stop)"
              exec python3 -m http.server "$port" --bind 127.0.0.1 --directory ${self.packages.${pkgs.stdenv.hostPlatform.system}.default}
            '';
          };

          # Works on the checkout in the current directory, not the store copy:
          # builds into ./dist, serves it, opens the browser, rebuilds on change.
          dev = pkgs.writeShellApplication {
            name = "antsloppic-dev";
            runtimeInputs = [ pkgs.perl pkgs.python3 pkgs.curl pkgs.coreutils pkgs.findutils ];
            text = ''
              if [ ! -f tools/build.pl ]; then
                echo "Run this from the root of the antsloppic checkout." >&2
                exit 1
              fi
              port="''${1:-8000}"
              url="http://localhost:$port/"

              perl tools/build.pl || echo "Build failed; fix the error and save to rebuild." >&2
              mkdir -p dist

              python3 -m http.server "$port" --bind 127.0.0.1 --directory dist 2>/dev/null &
              server=$!
              trap 'kill "$server" 2>/dev/null' EXIT INT TERM

              for _ in $(seq 50); do
                curl -fs -o /dev/null "$url" && break
                if ! kill -0 "$server" 2>/dev/null; then
                  echo "Could not start the server; is port $port in use? Try: nix run .#dev -- 9000" >&2
                  exit 1
                fi
                sleep 0.1
              done

              if command -v xdg-open >/dev/null; then xdg-open "$url" >/dev/null 2>&1 &
              elif command -v open >/dev/null; then open "$url"
              else echo "Open $url in your browser."
              fi

              echo "Antsloppic dev server on $url"
              echo "Watching src/ and tools/; saves rebuild dist/ (refresh the browser). Ctrl-C to stop."
              stamp=$(mktemp)
              while sleep 1; do
                if [ -n "$(find src tools -newer "$stamp" -print -quit)" ]; then
                  touch "$stamp"
                  perl tools/build.pl || echo "Build failed; fix the error and save to rebuild." >&2
                fi
              done
            '';
          };
        in
        {
          # `nix run` serves the built site; `nix run . -- 9000` picks a port.
          default = {
            type = "app";
            program = "${serve}/bin/antsloppic-serve";
            meta.description = "Build Antsloppic and serve it locally";
          };
          # `nix run .#dev` serves your working copy, opens the browser and rebuilds on save.
          dev = {
            type = "app";
            program = "${dev}/bin/antsloppic-dev";
            meta.description = "Serve the working copy with rebuild-on-save and open it in the browser";
          };
        }
        // pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          # `nix run .#og` re-renders social preview cards and icons into src/assets/.
          og = {
            type = "app";
            program = "${pkgs.writeShellApplication {
              name = "antsloppic-og";
              runtimeInputs = [ pkgs.perl ];
              text = ''
                if [ ! -f tools/og.pl ]; then
                  echo "Run this from the root of the antsloppic checkout." >&2
                  exit 1
                fi
                CHROMIUM=${pkgs.chromium}/bin/chromium exec perl tools/og.pl
              '';
            }}/bin/antsloppic-og";
            meta.description = "Render Open Graph cards and icons with headless Chromium";
          };
        });

      devShells = forAllSystems (pkgs: {
        # `nix develop`: perl for the build, python3 for a local server.
        default = pkgs.mkShell {
          packages = [ pkgs.perl pkgs.python3 ];
          shellHook = ''
            echo "Build: perl tools/build.pl    Serve: python3 -m http.server -d dist"
          '';
        };
      });

      checks = forAllSystems (pkgs: { build = self.packages.${pkgs.stdenv.hostPlatform.system}.default; });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
