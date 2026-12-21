{ pkgs, lib, ... }:

let
  # ponytail: upstream (stencil-hq/tern) has no flake; wrap the prebuilt release
  # tarball. Bump version + url + hash to update (url from
  # `curl -sI https://build.stencil.so/d/tern/latest/linux-x86_64`).
  version = "1.0.1";

  # dlopen'd at runtime (graphics, input, audio), so not caught by autoPatchelf
  runtimeLibs = with pkgs; [
    libGL
    vulkan-loader
    wayland
    libxkbcommon
    libxcb
    alsa-lib
    libpulseaudio
    pam
    pipewire # Wayland screen sharing
    webkitgtk_4_1 # embedded web views
  ];

  tern = pkgs.stdenv.mkDerivation {
    pname = "tern";
    inherit version;

    src = pkgs.fetchurl {
      url = "https://dl.stencil.so/builds/tern/20261220-234644-5803524/Tern-${version}-linux-x86_64.tar.gz";
      hash = "sha256-qfRVenGzHYBBJRl0kqe/fIhLm3tZ7EF+lfrjcYFf23E=";
    };

    nativeBuildInputs = with pkgs; [ autoPatchelfHook makeWrapper ];
    buildInputs = [ pkgs.stdenv.cc.cc.lib ] ++ runtimeLibs;

    dontBuild = true;
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 tern $out/bin/tern
      install -Dm644 LICENSE $out/share/licenses/tern/LICENSE
      wrapProgram $out/bin/tern \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath runtimeLibs} \
        --prefix GIO_EXTRA_MODULES : ${pkgs.glib-networking}/lib/gio/modules \
        --prefix PATH : ${lib.makeBinPath [ pkgs.bubblewrap ]} # WebKit's page sandbox
      runHook postInstall
    '';

    meta = {
      description = "Rust native terminal workspace";
      homepage = "https://stencil.so/tern";
      license = lib.licenses.mit;
      platforms = [ "x86_64-linux" ];
      mainProgram = "tern";
    };
  };
in
{
  home.packages = [ tern ];

  xdg.desktopEntries.tern = {
    name = "Tern";
    exec = "tern";
    terminal = false;
    categories = [ "System" "TerminalEmulator" ];
  };
}
