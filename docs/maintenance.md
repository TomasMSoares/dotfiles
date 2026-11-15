# Maintenance backlog

**Status:** open findings from a repo review (2026-11-09), roughly most useful first.
Tick items off or delete them as they're done.

## Neovim

- [ ] **`gr` waits a second before running** (`nvim/lua/config/keymaps.lua`)
  Neovim 0.11+ ships `grn`, `grr`, `gra` and `gri` as defaults. Because the
  buffer-local `gr` (Telescope references) is a prefix of those, nvim waits
  `timeoutlen` (1000 ms) after `gr` in case another key follows.
  Fix, either:
  - map Telescope references to `grr` instead (overrides the built-in), or
  - delete the four defaults in the `LspAttach` callback:
    `for _, k in ipairs({ "grn", "grr", "gra", "gri" }) do pcall(vim.keymap.del, "n", k) end`

- [ ] **markdown-preview can't rebuild** (`nvim/lua/plugins/markdown.lua`)
  `build = "cd app && yarn install"` needs `yarn`, which isn't installed. It
  only works now because it was built once before; the next update fails.
  Fix: `build = function() vim.fn["mkdp#util#install"]() end` (downloads a
  prebuilt binary, no yarn/node needed).

- [ ] **Delete the old jdtls cache** (one-off)
  Java workspaces moved from `~/.cache/jdtls/workspace` to
  `~/.cache/nvim/jdtls/workspace` (one per project root, see
  `nvim/ftplugin/java.lua`). Each project re-indexes once; after that the old
  folder (~220 MB) is unused: `rm -rf ~/.cache/jdtls`.

## tmux

- [ ] **Comment disagrees with `docs/plans/worktree-agents.md`** (`tmux/tmux.conf`)
  Line 92 says the planned worktree binding is `bind W`; the plan uses
  `prefix w` to create and `prefix W` to remove.

## Portability

- [ ] **`install.sh` doesn't check for the desktop tools**
  The missing-tools list covers terminal tools only. Add a Linux-only list for
  what Hyprland, waybar and the scripts call: `waybar`, `mako`, `awww`, `rofi`,
  `hyprshot`, `hypridle`, `hyprlock`, `hyprshutdown`, `brightnessctl`, `playerctl`,
  `networkmanager_dmenu`, `rofi-bluetooth`, `yay`, `paccache`.

- [ ] **`~/dotfiles` is hardcoded in three places**
  `.zshrc` (PATH), `hypr/hyprland.lua` (`hl.env("PATH", ...)`) and `claude/hooks.json`.
  `install.sh` works out the repo location itself, so cloning anywhere else
  silently breaks these. Either always clone to `~/dotfiles` (and say so in
  `install.sh --help`), or export a `DOTFILES` variable and use it in all three.

## Scripts

- [ ] **`git-done` assumes the default branch is `main`** (`scripts/git-done`)
  Repos on `master` (common on university GitLab) fail at `git switch`.
  Fix: default `TARGET_BRANCH` to
  `git symbolic-ref --short refs/remotes/origin/HEAD | sed 's|^origin/||'`,
  falling back to `main`.

## Cosmetic

- [ ] **sddm theme set to 1440×900** (`sddm/themes/sugar-candy/theme.conf`)
  `ScreenWidth` / `ScreenHeight` are the theme's defaults; both monitors are
  1920×1080. Only affects how the greeter scales its layout.

- [ ] **Settings that do nothing**
  - `ghostty/config`: `custom-shader-animation = always` while every shader is
    commented out.
  - `lazygit/config.yml`: `quit`, `quit-alt1` and `return` are lazygit's
    defaults, and the comment "If true, use the theme from the terminal"
    doesn't belong to any setting.
