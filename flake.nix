{
  description = "mluv dev shell.";

  inputs = {
      nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs:
    let
      supportedSystems = [ "aarch64-darwin" ];
      forEachSupportedSystem = f: inputs.nixpkgs.lib.genAttrs supportedSystems (system: f {
        pkgs = import inputs.nixpkgs { inherit system; };
      });
    in
    {
      devShells = forEachSupportedSystem ({ pkgs }: {
        default = pkgs.mkShell {
          packages = with pkgs; [ ocaml ocamlformat ] ++
            (with pkgs.ocamlPackages; [
              cohttp
              cohttp-lwt-unix
              dune_3
              findlib
              lwt
              ocaml-lsp
              ppx_yojson_conv
              yojson
            ]);
          shellHook = ''
            exec zsh
          '';
        };
      });
    };
}
