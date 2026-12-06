# Logitech G703 Hero

The shared desk mouse (USB ID `046d:4086`, LIGHTSPEED receiver).

| Setting | Value |
| :--- | :--- |
| DPI | 2400, one level (the DPI button does nothing) |
| Report rate | 1000 Hz |
| Buttons | As shipped, no remaps |
| Pointer acceleration | Off |
| Natural scroll | Off |

## macOS

- **DPI and rate:** G HUB, default profile, "Mouse settings" card with a single 2400 level and 1000 Hz. G HUB applies them while it runs, over whatever the onboard profile holds.
- **Acceleration:** System Settings → Mouse → Pointer acceleration off (`com.apple.mouse.linear` = 1).
- **Scroll:** Natural scrolling off (`com.apple.swipescrolldirection` = 0).

## Linux

- **Acceleration:** libinput's `flat` profile, set by Nix in both sessions: `input.mouse` in `configs/niri/config.kdl` and `services.libinput.mouse.accelProfile` in `modules/nixos/desktop.nix`.
- **Scroll:** natural scroll stays off (the libinput default).
- **DPI and rate:** written to the onboard profile with Piper or `ratbagctl` (ratbagd, `modules/nixos/desktop.nix`). They stay in the mouse, so this is needed once per mouse, not per host. `ratbagctl list` gives the device name ratbagd assigned (for example `thundering-gerbil`):

  ```bash
  d=thundering-gerbil
  ratbagctl $d profile 0 resolution 0 dpi set 2400
  ratbagctl $d profile 0 resolution default set 0
  ratbagctl $d profile 0 resolution active set 0
  for n in 1 2 3; do ratbagctl $d profile 0 resolution $n disabled set; done
  ratbagctl $d profile 0 rate set 1000
  ratbagctl $d info
  ```
