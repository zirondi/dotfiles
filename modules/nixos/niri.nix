{
  config,
  pkgs,
  lib,
  ...
}:

{
  # --- niri session (Wayland), next to i3 ---
  # niri replaces i3 (configs/design/decisions/0004-window-management-per-platform.md).
  # Until i3 leaves the repo both sessions are installed and ly offers both,
  # so a broken niri session is one logout away from i3. The surfaces come
  # ready-made from Noctalia (bar, launcher, notifications, lock, dock) instead
  # of eww, rofi and dunst, started by configs/niri/config.kdl itself so they
  # never run in the i3 session. Services shared with i3 that are X-only
  # carry ConditionEnvironment=!WAYLAND_DISPLAY (picom, xremap).
  programs.niri.enable = true; # session for ly, portals, gnome-keyring

  programs.noctalia = {
    enable = true;
    # NetworkManager (already on), bluetooth (i3.nix), UPower and
    # power-profiles-daemon for Noctalia's network, battery and power widgets
    recommendedServices.enable = true;
  };

  environment.systemPackages = with pkgs; [
    # niri starts it on demand for X11 windows (Steam, Proton games)
    xwayland-satellite
  ];

  # Linked out of the store like the other configs: niri reloads config.kdl
  # on save, no rebuild needed
  home-manager.users.zirondi =
    { config, ... }:
    {
      xdg.configFile."niri/config.kdl".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/configs/niri/config.kdl";
    };
}
