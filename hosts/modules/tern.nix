{ pkgs, lib, inputs, ... }:

let
  # ponytail: upstream (stencil-hq/tern) has no flake; wrap the prebuilt release
  # tarball. Bump version + url + hash to update (url from
  # `curl -sI https://build.stencil.so/d/tern/latest/linux-x86_64`).
  version = "1.0.1";

  # WPE WebKit, tern's preferred web engine (plays page audio/video; the
  # WebKitGTK fallback can't). Prebuilt via the nix-wpe-webkit Cachix cache.
  # Its media plugins and FDO backend come from the same nixpkgs pin it was
  # built against, so their libraries match.
  system = pkgs.stdenv.hostPlatform.system;
  wpewebkit = inputs.nix-wpe-webkit.packages.${system}.wpewebkit;
  wpePkgs = inputs.nix-wpe-webkit.inputs.nixpkgs.legacyPackages.${system};
  wpeLibs = [ wpewebkit wpePkgs.libwpe wpePkgs.libwpe-fdo ];
  gstPlugins = with wpePkgs.gst_all_1; [
    gstreamer.out # core elements (queue, typefind, ...); default output lacks them
    gst-plugins-base
    gst-plugins-good
    gst-plugins-bad
    gst-libav
  ];

  # dlopen'd at runtime (graphics, input, audio), so not caught by autoPatchelf.
  # Taken from WPE's nixpkgs pin, not the system's: WPE's web process runs on
  # that pin's older glibc and can't load libraries built for the newer one,
  # while tern itself runs these older builds fine.
  runtimeLibs = with wpePkgs; [
    libglvnd
    vulkan-loader
    wayland
    libxkbcommon
    libxcb
    alsa-lib
    libpulseaudio
    pam
    pipewire # Wayland screen sharing
  ] ++ [ pkgs.webkitgtk_4_1 ]; # fallback web engine if WPE fails

  # EGL/GBM from WPE's pin too: the system's Mesa (/run/opengl-driver) needs
  # the newer glibc, so WPE's web process can't load it ("Could not create WPE
  # EGL display").
  wpeMesa = wpePkgs.mesa;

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
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath (wpeLibs ++ runtimeLibs)} \
        --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : ${lib.makeSearchPath "lib/gstreamer-1.0" gstPlugins} \
        --set GST_PLUGIN_SCANNER ${wpePkgs.gst_all_1.gstreamer.out}/libexec/gstreamer-1.0/gst-plugin-scanner \
        --run 'export GST_REGISTRY_1_0="''${XDG_CACHE_HOME:-$HOME/.cache}/tern/gst-registry.bin"' \
        --prefix GIO_EXTRA_MODULES : ${wpePkgs.glib-networking}/lib/gio/modules \
        --set __EGL_VENDOR_LIBRARY_FILENAMES ${wpeMesa}/share/glvnd/egl_vendor.d/50_mesa.json \
        --set GBM_BACKENDS_PATH ${wpeMesa}/lib/gbm \
        --set LIBGL_DRIVERS_PATH ${wpeMesa}/lib/dri \
        --set LIBVA_DRIVERS_PATH ${wpeMesa}/lib/dri \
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
