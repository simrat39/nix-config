{ config, lib, pkgs, inputs, ... }:

let
  firebase-tools-node22 = pkgs.firebase-tools.override {
    buildNpmPackage = pkgs.buildNpmPackage.override { nodejs = pkgs.nodejs_22; };
  };
in
{
  imports = [
    inputs.dms.homeModules.dank-material-shell
    inputs.dms.homeModules.niri
    inputs.nixcord.homeModules.nixcord
    inputs.spicetify-nix.homeManagerModules.spicetify

    ./modules/git.nix
    ./modules/brave.nix
    ./modules/tofi.nix
    ./modules/niri/niri.nix
    ./modules/nixcord.nix
    ./modules/zoxide.nix
    ./modules/xdg.nix
    ./modules/zsh.nix
    ./modules/ssh.nix
    ./modules/nvim/nvim.nix
    ./modules/vscode.nix
    ./modules/spicetify.nix
    ./modules/dms/dms.nix
    ./modules/librepods/librepods.nix
    ./modules/synara.nix
    ./modules/orca.nix
  ];

  home.username = "simrat39";
  home.homeDirectory = "/home/simrat39";

  # Don't bump on Home Manager updates; read its release notes first.
  home.stateVersion = "25.05";

  home.packages = with pkgs; [
    wl-clipboard
    dconf

    eza
    bat
    ripgrep
    claude-code
    herdr
    android-tools
    python3
    microfetch
    zip
    unzip
    ktlint
    nodejs
    mkcert
    dust
    graphviz

    ruby
    gcc
    gnumake

    jdk
    kotlin
    gradle

    scrcpy
    mpv
    android-studio
    flutter
    firefox
    nautilus
    eog
    electron-bin

    firebase-tools-node22
    stremio-linux-shell

    opencode
    opencode-desktop
    inputs.t3code.packages.${pkgs.stdenv.hostPlatform.system}.t3-code-nightly
    inputs.ardia.packages.${pkgs.stdenv.hostPlatform.system}.default

    obsidian
    google-chrome
    (google-cloud-sdk.withExtraComponents [ google-cloud-sdk.components.cloud-run-proxy ])

    localtunnel
    tcpdump
    stripe-cli
    sentry-cli

    just
    lsof

    ffmpeg
    wayscriber

    prismlauncher
    ruff

    openssl
  ];

  home.file = {
    ".ideavimrc".text = ''
      " Tab navigation keymaps
      nnoremap <Tab> :action NextTab<CR>
      nnoremap <S-Tab> :action PreviousTab<CR>
      nnoremap <Space>x :action CloseContent<CR>
      nmap ge :action GotoNextError<CR>
      nmap gE :action GotoPreviousError<CR>
    '';
  };

  home.sessionVariables = {
    EDITOR = "nvim";
    NIXOS_OZONE_WL = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "wayland";
    ANDROID_HOME = "${config.home.homeDirectory}/Android/Sdk";
    ANDROID_SDK_ROOT = "${config.home.homeDirectory}/Android/Sdk";
  };

  programs.home-manager.enable = true;

  programs.kitty = {
    enable = true;
    settings = {
      # Disable kitty's config auto-reload watcher. The config is a read-only
      # /nix/store symlink (home-manager managed), so live-reload is useless here,
      # and stylix injects an `include` of a bare /nix/store path whose watcher
      # recurses into the store and exhausts inotify watches. Negative = disabled.
      auto_reload_config = -1;
      adjust_line_height = "140%";
      enable_audio_bell = "no";
      cursor_trail = 3;
      cursor_trail_decay = "0.1 0.4";
      adjust_column_width = 0;
      linux_display_server = "wayland";
    };
  };

  stylix.icons = {
    enable = true;
    package = pkgs.gruvbox-plus-icons;
    dark = "Gruvbox-Plus-Dark";
    light = "Gruvbox-Plus-Light";
  };

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
      obs-backgroundremoval
      obs-pipewire-audio-capture
      obs-vaapi #optional AMD hardware acceleration
      obs-gstreamer
      obs-vkcapture
    ];
  };
}
