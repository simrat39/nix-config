{ config, pkgs, ... }:

{
  imports = [
    # Hardware configuration
    ./hardware-configuration.nix
    # Shared configuration
    ../configuration.nix
  ];

  # Machine-specific settings
  networking.hostName = "simbook";

  # Laptop power management (AMD)
  services.tlp.enable = true;
  services.upower.enable = true;

  # Required for reliable audio/mic support on ThinkPad P16s Gen 2 AMD.
  hardware.firmware = with pkgs; [
    alsa-firmware
    sof-firmware
  ];
}
