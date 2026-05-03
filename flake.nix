{
  description = "notebooklm-mcp with Nix-managed Chromium";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = {
    self,
    nixpkgs,
    flake-utils,
  }:
    flake-utils.lib.eachDefaultSystem (system: let
      pkgs = nixpkgs.legacyPackages.${system};

      notebooklm-mcp = pkgs.buildNpmPackage {
        pname = "notebooklm-mcp";
        # pulled from package.json automatically
        version = (builtins.fromJSON (builtins.readFile ./package.json)).version;

        src = ./.;

        npmDepsHash = "sha256-CjWjj/aOwdUJmEuyJiam5CeXDGK9/8Dwrzdm6GENO+M=";

        # Skip patchright's postinstall browser download
        npmInstallFlags = ["--ignore-scripts"];

        buildPhase = ''
          npm run build
        '';

        installPhase = ''
          mkdir -p $out/lib/notebooklm-mcp $out/bin

          cp -r dist package.json node_modules $out/lib/notebooklm-mcp/

          # Fix both revisions and both directory name variants patchright looks for
          mkdir -p $out/lib/notebooklm-mcp/node_modules/patchright-core/.local-browsers/chromium-1217/chrome-linux64
          mkdir -p $out/lib/notebooklm-mcp/node_modules/patchright-core/.local-browsers/chromium-1194/chrome-linux

          ln -s ${pkgs.chromium}/bin/chromium \
            $out/lib/notebooklm-mcp/node_modules/patchright-core/.local-browsers/chromium-1217/chrome-linux64/chrome
          ln -s ${pkgs.chromium}/bin/chromium \
            $out/lib/notebooklm-mcp/node_modules/patchright-core/.local-browsers/chromium-1194/chrome-linux/chrome

          cat > $out/bin/notebooklm-mcp <<EOF
          #!/bin/sh
          export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
          export PLAYWRIGHT_BROWSERS_PATH=0
          exec ${pkgs.nodejs_22}/bin/node $out/lib/notebooklm-mcp/dist/index.js "\$@"
          EOF
          chmod +x $out/bin/notebooklm-mcp
        '';

        meta = {
          description = "MCP server for NotebookLM with Nix-managed Chromium";
          license = pkgs.lib.licenses.mit;
          platforms = pkgs.lib.platforms.linux;
        };
      };
    in {
      packages.default = notebooklm-mcp;

      apps.default = {
        type = "app";
        program = "${notebooklm-mcp}/bin/notebooklm-mcp";
      };

      devShells.default = pkgs.mkShell {
        buildInputs = [pkgs.nodejs_22 pkgs.chromium];
        shellHook = ''
          export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
          export PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH="${pkgs.chromium}/bin/chromium"
          echo "notebooklm-mcp dev shell ready"
        '';
      };
    });
}
