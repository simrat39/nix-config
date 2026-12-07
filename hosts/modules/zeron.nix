{ pkgs, inputs, ... }:

let
  # Built from the official repo (flake input `zeron`, non-flake). Update with `nix flake update zeron`.
  src = inputs.zeron;
  zeron = pkgs.rustPlatform.buildRustPackage {
    pname = "zeron";
    version = (builtins.fromTOML (builtins.readFile "${src}/Cargo.toml")).workspace.package.version;
    inherit src;
    cargoLock = {
      lockFile = "${src}/Cargo.lock";
      allowBuiltinFetchGit = true; # git deps (gpui fork etc.) are pinned by rev in Cargo.lock
    };
    cargoBuildFlags = [ "-p" "zeron" ];
    doCheck = false; # the full suite is huge

    nativeBuildInputs = with pkgs; [ pkg-config cmake perl rustPlatform.bindgenHook autoPatchelfHook wrapGAppsHook3 ];
    buildInputs = with pkgs; [
      openssl sqlite zstd zlib alsa-lib fontconfig freetype libgit2
      libxkbcommon wayland libxcb libx11
      glib gtk3 webkitgtk_4_1 libsoup_3 json-glib onnxruntime
    ];
    # ort-sys would otherwise download onnxruntime at build time
    ORT_LIB_PATH = "${pkgs.onnxruntime}/lib";
    ORT_LIB_LOCATION = "${pkgs.onnxruntime}/lib";
    ORT_PREFER_DYNAMIC_LINK = "1";
    # dlopen'd at runtime, not in DT_NEEDED
    runtimeDependencies = with pkgs; [ vulkan-loader wayland libxkbcommon libGL webkitgtk_4_1 ];

    postInstall = ''
      install -Dm644 dist/zeron.desktop $out/share/applications/zeron.desktop
      install -Dm644 dist/zeron.png $out/share/icons/hicolor/1024x1024/apps/zeron.png
    '';
  };
in
{
  home.packages = [ zeron ];
}
