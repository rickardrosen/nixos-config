{ config, frameworkScreenshot, ... }:

{
  programs.niri.enable = true;

  environment.etc."niri/config.kdl".text = ''
    cursor {
        xcursor-theme ${builtins.toJSON config.environment.sessionVariables.XCURSOR_THEME}
        xcursor-size ${config.environment.sessionVariables.XCURSOR_SIZE}
    }

    screenshot-path ${builtins.toJSON "${frameworkScreenshot.directory}/${frameworkScreenshot.filename}.png"}

    ${builtins.readFile ./niri.kdl}
  '';
  systemd.user.services.niri.environment.NIRI_CONFIG = "/etc/niri/config.kdl";

  xdg.portal.config.niri = {
    "org.freedesktop.impl.portal.FileChooser" = [ "luciole" "gtk" ];
    "org.freedesktop.impl.portal.ScreenCast" = "gnome";
    "org.freedesktop.impl.portal.Screenshot" = "gnome";
  };
}
