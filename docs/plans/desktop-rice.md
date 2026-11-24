# Coherent desktop: one palette, one shell

**Status:** plan, not implemented

## Problem

The desktop is a set of separate tools that were each configured on their own:

| Piece        | Tool                 | Colors today                                   |
| ------------ | -------------------- | ---------------------------------------------- |
| Bar          | waybar               | own `style.css`                                |
| Notifications| mako                 | hardcoded "example" Catppuccin-ish palette     |
| Launcher     | rofi                 | default theme (no config in the repo)          |
| Lock screen  | hyprlock             | grey on a screenshot, own values               |
| Login        | sddm (sugar-candy)   | own theme, unrelated to the rest               |
| Terminal     | ghostty              | `#292320`                                      |
| Editor       | nvim                 | colorscheme plugin                             |
| Wallpaper    | awww                 | not connected to anything                      |

Nothing shares a palette, and nothing is animated beyond Hyprland's defaults.
Changing the wallpaper changes nothing else. The goal is that it does: one source
of truth for colors, and ideally one shell that draws the bar, notifications,
launcher and lock screen.

## What Quickshell would and wouldn't replace

Quickshell is a QML toolkit for building shell components. It has built-in
modules for notifications (it can be the notification daemon), desktop entries
(app launcher), session lock (a lock screen), Hyprland workspaces and windows,
PipeWire, MPRIS, system tray, battery, and so on.

| Today       | Quickshell?  | Notes                                                                                     |
| ----------- | ------------ | ----------------------------------------------------------------------------------------- |
| waybar      | **Yes**      | The main use case. Needs the most work.                                                   |
| mako        | **Yes**      | Quickshell can own `org.freedesktop.Notifications`, so notifications can animate and match the bar. `notify-send` and `tmux-agent-state` keep working. Only one daemon can run, so mako goes. |
| rofi        | **Optional** | A QML launcher is nicer and animated, but rofi is fine if themed. Do it last.             |
| hyprlock    | **Optional** | Possible via `WlSessionLock`. Locking is security-sensitive: a crash of the lock client must not unlock. Keep hyprlock until the Quickshell one has proven itself, or just theme hyprlock. |
| sddm        | **No**       | The login screen runs before your session, as a different program (sddm-greeter), so Quickshell is not available there. See "Login screen" below. |
| awww        | No           | Stays as the wallpaper daemon. Quickshell could draw the wallpaper itself, but awww's transitions are good already. |

## Architecture

```
wallpaper ──> matugen ──> generated color files ──┬─> Quickshell (bar, notifications, launcher, lock)
                                                  ├─> hyprland.lua (border colors)
                                                  ├─> ghostty, tmux, nvim, rofi, hyprlock
                                                  └─> sddm (copy step, needs sudo)
```

Everything reads colors from files that matugen generates from the current
wallpaper. Nothing has a hardcoded palette anymore.

### Where things live in the repo

```
theme/
  matugen/config.toml          # which templates go where
  matugen/templates/           # one template per consumer
    colors.qml                 # Quickshell (a QML singleton)
    hyprland-colors.lua        # required by hyprland.lua
    ghostty.conf
    tmux.conf
    hyprlock.conf
    rofi.rasi
    nvim.lua
quickshell/                    # the shell itself, linked to ~/.config/quickshell
scripts/set-wallpaper          # awww img + matugen image + reload consumers
```

Generated output goes to `~/.cache` or a gitignored folder, not into the repo,
so wallpaper changes don't dirty git.

## Phases

Each phase leaves a working desktop, so you can stop after any of them.

### 1. Palette plumbing (no new shell yet)

Goal: changing the wallpaper recolors what you already have.

- [ ] Install `matugen`.
- [ ] `scripts/set-wallpaper <img>`: runs `awww img` with a transition, then
      `matugen image <img>`, then reloads consumers (`hyprctl reload`, `tmux
      source`, SIGUSR for ghostty, `makoctl reload`).
- [ ] Templates for: Hyprland borders, ghostty, tmux, hyprlock, mako, and a
      rofi theme (rofi currently has no config in the repo, add one to `rofi/`).
- [ ] Decide on a fixed palette alternative (e.g. keep a hand-picked scheme)
      for people who don't want colors to follow the wallpaper. matugen can
      also generate from a fixed source color.
- [ ] Add the new links to `install.sh`.

### 2. Hyprland polish (cheap, high visual impact)

- [ ] Animations: custom bezier curves, workspace slide, window pop-in, fade
      and layer (bar/notification) animations.
- [ ] Rounded corners, blur, shadow, tuned gaps and border (gradient border
      from matugen colors, animated angle).
- [ ] Check the cost on this laptop's GPU: blur is the main thing to turn down
      if it gets heavy.

### 3. Quickshell bar (replaces waybar)

- [ ] Install `quickshell`. Start from a small config, not a big one.
- [ ] Bar with the same modules as waybar today: workspaces, clock, network,
      bluetooth, volume, battery.
- [ ] Then the parts waybar can't do: animated workspace indicator, popups
      that grow out of the bar (calendar, volume mixer, wifi list), media
      widget (MPRIS).
- [ ] `import "colors"` from the matugen-generated QML file.
- [ ] Optional reference: look at end-4's illogical-impulse and Caelestia for
      ideas and patterns. Borrow pieces, don't adopt a whole config you don't
      understand.
- [ ] Swap `"waybar"` for `"quickshell"` in the autostart list in
      `hypr/hyprland.lua`. Delete `waybar/` once happy.

### 4. Notifications (replaces mako)

- [ ] Notification server in Quickshell with slide-in animation, urgency
      colors, and the same `category=agent` handling mako has now (orange
      while waiting, green on "Done"; see `scripts/tmux-agent-state`).
- [ ] Remove `mako` from autostart; delete `mako/` and its link in `install.sh`.
- [ ] Possibly a notification history panel in the bar.

### 5. Lock screen and launcher (optional)

- [ ] **Lock:** first just theme hyprlock from matugen colors with a blurred
      wallpaper and nicer clock (small win, low risk). Only then consider a
      Quickshell `WlSessionLock`, with `hypridle` still triggering it.
- [ ] **Launcher:** QML app launcher (fuzzy search over desktop entries) with
      an animated popup. Keep rofi for `rofi-bluetooth` and
      `networkmanager_dmenu` until those get QML replacements.
- [ ] Other candidates: power menu, volume/brightness OSD, clipboard history.

### 6. Login screen

Quickshell can't replace sddm, so the realistic options are:

1. **Keep sddm, theme it with matugen colors.** Add a template for
   `sddm/themes/sugar-candy/theme.conf` and copy it in with `install.sh
   --sddm` (already needs sudo). The wallpaper can be copied there as well.
   Lowest effort, and enough for it to look related.
2. **Autologin + hyprlock as the "login".** If the disk is encrypted, the LUKS
   passphrase is already the real gate. sddm autologin into Hyprland, which
   locks immediately, so you see one lock screen and no separate login screen.
   Removes the disconnect entirely.
3. **greetd + a Quickshell/Hyprland-based greeter.** Matches the lock screen
   exactly, but it's a rarely-trodden path with fiddly debugging, and a broken
   greeter means no login. Only worth it if 1 and 2 aren't enough.

Recommended order: do 1, and consider 2 if the disk is encrypted.

## Open decisions

- [ ] Should colors follow the wallpaper, or stay on a fixed scheme most of the time?
- [ ] Is the disk encrypted (decides whether option 2 for login is reasonable)?
- [ ] Keep rofi, or move the launcher into Quickshell?
- [ ] How far to take the lock screen: theme hyprlock, or write a Quickshell one?
- [ ] nvim: follow matugen via a generated colorscheme file, or keep the plugin theme?

## Risks

- Quickshell is young and its API changes. Pin the version, and keep waybar's
  config around until the Quickshell bar has been used daily for a while.
- A broken bar or notification daemon is annoying but recoverable from a TTY.
  A broken lock screen or greeter is worse, which is why those come last.
- Matugen palettes can produce low-contrast pairs on some wallpapers. Check
  contrast on the terminal and notification text before relying on it.
