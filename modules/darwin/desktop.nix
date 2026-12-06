{
  config,
  pkgs,
  lib,
  ...
}:

{
  # --- macOS desktop (twin of modules/nixos/desktop.nix) ---
  # Dock on the right, like the eww dock on Linux (configs/eww)
  system.defaults.dock.orientation = "right";

  # Cmd+Ctrl+drag moves a window from anywhere on it, like $mod+drag on i3
  # (configs/design/WINDOWS.md). Apps pick it up when they next start.
  system.defaults.NSGlobalDomain.NSWindowShouldDragOnGesture = true;

  # Native menu bar always visible. SketchyBar hid it (_HIHideMenuBar) and
  # macOS keeps a default after its option is removed, so set it back here.
  system.defaults.NSGlobalDomain._HIHideMenuBar = false;

  # Calendar sync (modules/shared/calendar.nix) every 15 minutes, like the
  # systemd timer on Linux
  launchd.user.agents.vdirsyncer = {
    path = [ config.environment.systemPath ];
    serviceConfig = {
      # Only once the calendars were set up (`vdirsyncer discover`), like the
      # ConditionPathExists of the systemd unit on Linux
      ProgramArguments = [
        "/bin/sh"
        "-c"
        "test -d \"$HOME/.local/share/vdirsyncer/status\" || exit 0; exec ${pkgs.vdirsyncer}/bin/vdirsyncer sync"
      ];
      StartInterval = 900;
      RunAtLoad = true;
      StandardErrorPath = "/tmp/vdirsyncer.err.log";
    };
  };
}
