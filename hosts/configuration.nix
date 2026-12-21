# Shared configuration across all machines
{ config, pkgs, ... }:

{
  imports = [
    ./modules/stylix.nix
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      # AMD GPU drivers (RADV is enabled by default)
      rocmPackages.clr.icd

      # Video acceleration
      libva
      libvdpau-va-gl
      libva-vdpau-driver
    ];
  };


  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  boot.supportedFilesystems = [ "ntfs" ];

  # OBS virtual camera
  boot.extraModulePackages = [ config.boot.kernelPackages.v4l2loopback ];
  boot.kernelModules = [ "v4l2loopback" ];
  boot.extraModprobeConfig = ''
    options v4l2loopback devices=1 video_nr=1 card_label="OBS Virtual Camera" exclusive_caps=1
  '';

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.extra-substituters = [ "https://nix-wpe-webkit.cachix.org" ];
  nix.settings.extra-trusted-public-keys = [ "nix-wpe-webkit.cachix.org-1:ItCjHkz1Y5QcwqI9cTGNWHzcox4EqcXqKvOygxpwYHE=" ];

  # Enable networking
  networking.networkmanager.enable = true;
  networking.nameservers = [ "8.8.8.8" "8.8.4.4" ];
  networking.firewall.allowedUDPPorts = [ 7742 8889 8892 7777 ];
  networking.firewall.allowedTCPPorts = [ 3000 7777 3773 ];

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_CA.UTF-8";

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.simrat39 = {
    isNormalUser = true;
    description = "Simrat Grewal";
    extraGroups = [ "networkmanager" "wheel" "kvm" "video" "docker" ];
    packages = with pkgs; [];
    shell = pkgs.zsh;
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    sbctl
    efibootmgr
    gruvbox-plus-icons
    claude-desktop
    winboat
    freerdp
    docker-compose

    # X11 apps (Steam etc.) under niri
    # ponytail: pinned to 0.8.1, 0.8.2 closes Steam's hover menus instantly
    # (Supreeeme/xwayland-satellite#503). Drop the override once fixed upstream.
    (xwayland-satellite.overrideAttrs (old: rec {
      version = "0.8.1";
      src = fetchFromGitHub {
        owner = "Supreeeme";
        repo = "xwayland-satellite";
        rev = "v${version}";
        hash = "sha256-BUE41HjLIGPjq3U8VXPjf8asH8GaMI7FYdgrIHKFMXA=";
      };
      cargoDeps = rustPlatform.fetchCargoVendor {
        inherit src;
        hash = "sha256-16L6gsvze+m7XCJlOA1lsPNELE3D364ef2FTdkh0rVY=";
      };
    }))

    # GPU/Graphics utilities
    mesa
    vulkan-tools
    mesa-demos

    # Gaming
    mangohud
    protonup-qt
  ];

  programs.zsh.enable = true;

  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "simrat39" ];
  };

  # Gaming
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    gamescopeSession.enable = true;
  };
  programs.gamemode.enable = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.05"; # Did you read the comment?

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  security.rtkit.enable = true;

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  services.gnome.gnome-keyring.enable = true;

  services.gvfs.enable = true;

  # Let wheel users mount internal drives from Nautilus without a password
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.udisks2.filesystem-mount-system" &&
          subject.isInGroup("wheel")) {
        return polkit.Result.YES;
      }
    });
  '';

  programs.nix-ld.enable = true;
  # libs for T3 Code's downloaded chrome-headless-shell (`t3 browser setup` wants apt)
  programs.nix-ld.libraries = with pkgs; [
    glib nspr nss at-spi2-core dbus expat libgbm libxkbcommon systemd alsa-lib
    libx11 libxcomposite libxdamage libxext libxfixes libxrandr libxcb
  ];

  virtualisation.docker = {
    enable = true;
  };

  systemd.settings.Manager.DefaultLimitNOFILE = "65536:524288";
  systemd.user.settings.Manager.DefaultLimitNOFILE = "65536:524288";

  security.pam.loginLimits = [
    { domain = "*"; type = "soft"; item = "nofile"; value = "65536"; }
    { domain = "*"; type = "hard"; item = "nofile"; value = "524288"; }
  ];
}
