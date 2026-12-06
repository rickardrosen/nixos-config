{
  programs.niri.enable = true;

  environment.etc."niri/config.kdl".source = ./niri.kdl;
  systemd.user.services.niri.environment.NIRI_CONFIG = "/etc/niri/config.kdl";

  xdg.portal.config.niri = {
    "org.freedesktop.impl.portal.FileChooser" = [ "luciole" "gtk" ];
    "org.freedesktop.impl.portal.ScreenCast" = "gnome";
    "org.freedesktop.impl.portal.Screenshot" = "gnome";
  };
}
