{ pkgs, lib, ... }:

let
  # ponytail: wrap the prebuilt release binary (upstream's flake builds Rust+Bun
  # from source, which is slow). Bump version + hash to update. omp's built-in
  # self-updater can't write to the store; update here instead.
  version = "19.8.6";

  omp = pkgs.stdenv.mkDerivation {
    pname = "omp";
    inherit version;

    src = pkgs.fetchurl {
      url = "https://github.com/can1357/oh-my-pi/releases/download/v${version}/omp-linux-x64";
      hash = "sha256-22FELLiS/xV3EkJDIlUSGlatwW+CBNvg9P2NwELjbRQ=";
    };

    dontUnpack = true;
    dontBuild = true;
    # Bun-compiled binary carries its payload in the ELF; stripping destroys it
    dontStrip = true;

    nativeBuildInputs = [ pkgs.autoPatchelfHook ];
    buildInputs = [ pkgs.stdenv.cc.cc.lib ];

    installPhase = ''
      runHook preInstall
      install -Dm755 $src $out/bin/omp
      runHook postInstall
    '';

    meta = {
      description = "oh-my-pi coding agent";
      homepage = "https://omp.sh";
      license = lib.licenses.mit;
      platforms = [ "x86_64-linux" ];
      mainProgram = "omp";
    };
  };
in
{
  home.packages = [ omp ];
}
