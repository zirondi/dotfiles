# Window management is per platform; shortcuts and surfaces stay shared

Shortcuts (`KEYMAP.md`) and surfaces (notifications, launcher, menus, colors and type from `THEME.md`) keep following this design system on both platforms. How windows are arranged, and how they move, is now each platform's own. AeroSpace was abandoned on the Mac (multi-monitor trouble and the bugs in `TODO.md`), and macOS cannot be bent into the tiling model the Linux side wants.

- **macOS:** Rectangle snaps windows (halves, thirds, maximize, move between displays) under `$mod`. The native menu bar stays: the MacBook Pro's notch sits in the middle of it, so a centered clock is impossible on the built-in display, and no replacement for SketchyBar is mature enough to give up the native items. The bar becomes a Linux-only surface. AeroSpace, SketchyBar and their `KEYMAP.md` columns leave with the Mac mini's workstation role.
- **Linux:** niri (scrolling tiling, one strip per monitor) replaces i3, Wayland-native, on `torre` and later `nitro5`. eww, rofi and dunst stay; i3lock gives way to a Wayland lock. niri is its own flake input, pinned and updated only in a planned window, after a build in the `torre-vm` configuration. xremap keeps the per-app `Super`→`Ctrl` translation through its niri support.

**Amended 2026-11-21:** niri reached `nitro5` before `torre`, as a second session next to i3 (`modules/nixos/niri.nix`, `configs/niri/config.kdl`). Its surfaces come ready-made from Noctalia (bar, dock, launcher, notifications, lock) instead of eww, rofi and dunst, which stay in the i3 session only. Bringing Noctalia to `THEME.md` and `KEYMAP.md`, or porting eww back, is open work; the niri binds already follow the `KEYMAP.md` layers (`$mod` = `Super+Ctrl`).

This partly supersedes 0003 (no motion in v1): niri's window and workspace animations are allowed on Linux with no macOS counterpart. Surfaces still have no motion until a v2 decision. 0002 (JankyBorders) is to revisit once AeroSpace is gone.

## Keyboard

One rule, by position: the key next to the space bar is `Cmd` on macOS and `Super` on Linux. The layout is US International on both (`U.S. International – PC` on macOS, `us` with the `intl` variant on Linux); `nitro5` keeps ABNT2 for its built-in keyboard.

- A programmable keyboard (the planned custom split) sends the Mac order from its firmware (Ctrl, Option, Cmd, Space). macOS needs nothing; keyd skips that device by ID.
- A fixed PC keyboard (the Logitech G915 today) keeps the PC order: keyd swaps left `Alt` and `Super` on Linux, and a Karabiner rule for that device alone swaps `Option` and `Cmd` on macOS.
