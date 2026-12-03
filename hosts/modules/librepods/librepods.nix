{ config, pkgs, ... }:

let
  # ponytail: nixpkgs' librepods (2025-12) predates librepods-ctl; track upstream main.
  # status-json.patch makes librepods write $XDG_RUNTIME_DIR/librepods/status.json
  # (read by the DMS AirPods widget) and adds `librepods-ctl ca:on|ca:off`.
  librepods = pkgs.librepods.overrideAttrs (old: {
    version = "0.1.0-unstable-2026-10-16";
    src = pkgs.fetchFromGitHub {
      owner = "kavishdevar";
      repo = "librepods";
      rev = "89356c08cea3db0b6b54792d9329d09a87cc85fa";
      hash = "sha256-R84mSviNoDAh5uQhUKBnsOf850E8fCHvDlWKWCBtZF4=";
    };
    patches = (old.patches or [ ]) ++ [ ./status-json.patch ];
    # patch paths are relative to the repo root, not sourceRoot
    patchFlags = [ "-p2" ];
  });
in
{
  home.packages = [ librepods ];

  systemd.user.services.librepods = {
    Unit = {
      Description = "LibrePods AirPods daemon";
      PartOf = [ config.wayland.systemd.target ];
      After = [ config.wayland.systemd.target ];
    };
    Service = {
      ExecStart = "${librepods}/bin/librepods --hide";
      # stylix's QT_STYLE_OVERRIDE=kvantum isn't a Qt Quick Controls style, so Main.qml fails to load
      UnsetEnvironment = [ "QT_STYLE_OVERRIDE" ];
      ExecStopPost = "${pkgs.coreutils}/bin/rm -f %t/librepods/status.json";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ config.wayland.systemd.target ];
  };

  programs.dank-material-shell = {
    managePluginSettings = true;
    plugins.airpods.src = pkgs.runCommand "dms-airpods-plugin" { } ''
      cp -r ${./dms-plugin} $out
      chmod -R u+w $out
      substituteInPlace $out/AirPodsWidget.qml \
        --replace-fail '"librepods-ctl"' '"${librepods}/bin/librepods-ctl"'
    '';
  };
}
