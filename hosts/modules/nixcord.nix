{ config, pkgs, ... }:
{
  programs.nixcord = {
    enable = true;          # Enable Nixcord (It also installs Discord)
    vesktop.enable = true;  # Vesktop
    # nixpkgs' Vesktop 1.6.7 uses HeadingTertiary, which current Vencord removed,
    # so the screenshare picker crashes (React #130). Backport upstream f754878;
    # drop once nixpkgs ships Vesktop >= 1.6.9.
    vesktop.package = pkgs.vesktop.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./vesktop-heading.patch ];
    });
    discord.silenceNoModClientWarning = true;
  };
}
