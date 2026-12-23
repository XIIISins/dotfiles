# dotfiles

Configs for fish, tmux, Ghostty, Hammerspoon, Karabiner, Neovim, lazygit and
git. Everything lives in `config/`, which mirrors `~/.config`; `install.sh`
symlinks each directory into place, so editing a config edits the repo.

## Use

```sh
./install.sh -n          # dry run: shows what would be backed up and linked
./install.sh             # link everything (existing dirs are backed up)
./install.sh status      # what is linked
./install.sh link tmux   # one package only
./install.sh hooks       # re-run post-link steps (Hammerspoon path, Claude plugins, Zen profile links)
./install.sh unlink fish # replace the symlink with a real copy of the files
./install.sh --server    # server: switch this fresh clone to the `server` branch and install that
```

`--server` is for a fresh clone on a server (bash, tmux, nvim and git only). It refuses to run in a
checkout that is already linked into `~/.config` or has uncommitted changes, since switching
branches would rewrite the live configs.

Existing directories are moved to `<name>.bak-<timestamp>`.

`link` and `hooks` also set `core.hooksPath` to `.githooks`, which enables the pre-commit hook: gitleaks
on the staged changes, then per language on the staged files: shellcheck (sh), `fish_indent --check` and
`fish -n` (fish), `luajit -bl` (lua), `jq` (json), yamllint (yaml), `node --check` (js), `tsc` (usage-band),
`palette/render --check` and a `tmux source-file -n` parse. A missing tool is skipped with a notice.
`.githooks/pre-commit --all` checks every tracked file.

Claude Code runs the same checks on every file it edits (`.claude/settings.json`, a PostToolUse hook
calling `.claude/hooks/check-edit`, which runs `.githooks/pre-commit --files <path>`; no gitleaks until
the commit), and for a file under `config/<name>/` it also checks that `install.sh` lists the package.
A failure goes back to Claude to fix; a pass is silent.

`hammerspoon`, `karabiner` and `zen` are skipped outside macOS. On first link,
machine-local files that are gitignored (fish_variables, tmux plugins,
symlinks into other repos, ...) are copied from the old directory into the
repo directory so nothing breaks. The backup stays complete.

## Layout

- `fish`: `config.fish` sources `config-osx.fish` / `config-linux.fish` /
  `config-windows.fish`, then `~/.config/local/fish/config.fish` if present
  (machine-local, outside the repo; the old `config-local.fish` is still
  read). Plugins are listed in `fish_plugins`, each pinned to a tag or
  commit (`owner/repo@ref`); `fisher_outdated` shows which pins are behind
  upstream (tag pins against the newest tag, commit pins against HEAD), and
  an interactive shell runs it weekly in the background and prints the result
  on the next start; changing `fish_plugins` drops that result and checks
  again. Plugin files are not tracked: on a fresh machine the
  first interactive shell installs fisher (pinned), runs `fisher update`,
  applies `tide-settings.fish` and restarts. Needs `curl`, `git` and network.
  Abbreviations (git, `!!`) are in `config.fish` and need
  fish 3.6+. The `fzf_*` functions are fzf pickers with a short abbreviation
  each: `fb` git branch, `fw` git worktree, `fsh` ssh host (from
  `~/.ssh/config` and the files it `Include`s; grouped by the `role=` comment
  `netbox_ssh` writes, or `site=` / `none` via `FZF_SSH_GROUP_BY`). Ctrl+S picks an ssh host too: on an empty
  line it runs `ssh <host>`, otherwise it inserts the host at the cursor
  (`scp file <C-s>:/tmp`). Ctrl+G opens zoxide's `zi`, styled like the other pickers via
  `_ZO_FZF_OPTS` in `conf.d/tool_theme.fish`. `netbox_ssh` rewrites `~/.ssh/config.d/netbox`
  with a `Host` per active NetBox device and VM (primary IP, plus a `role=` /
  `site=` comment); it needs `curl`, `jq`, `NETBOX_URL` and the file
  `~/.config/local/fish/netbox-token` (`Bearer <token>`, mode 600), both
  machine-local. An optional `~/.config/local/fish/netbox-ssh-roles` adds
  ssh settings (`[role=dns]` or `[name=host]` sections of `User`,
  `IdentitiesOnly`, ...) to the matching entries, and a bare `Skip` leaves
  the host out; see `netbox_ssh help`. `workproxy [start|stop|status]` runs a
  SOCKS5 proxy on `localhost:1080` (`WORKPROXY_PORT`) through the work laptop
  for reaching internal pages while WFH, and forwards the laptop's
  `localhost:8080` (`WORKPROXY_PORTS`, the startpage) to the same local port;
  it needs the machine-local ssh host
  `workproxy` in `~/.ssh/config.d/workproxy` (`HostName`, `User`) and Remote
  Login on the laptop.
- `tmux`: plugins are installed by tpm; `tmux.conf` clones tpm and installs
  them on a fresh machine (needs git). `notify.sh` is the notch-style
  notification popup. `layouts.sh` is the named layout selector (prefix `a`
  picks, prefix `A` saves the current layout); the layouts are kept in
  `layouts` and need tmux 3.8 (JSON layout strings). `teams.sh` opens
  teams-cli in a popup on prefix `t` (a `teams` session that keeps running
  when it closes) and, while it is closed, counts new Teams messages in the
  status line with a notch per new one (needs `teams` and `jq`).
- `palette`: the TokyoNight Moon colours as data (`tokyonight-moon.palette`)
  plus `render`, a POSIX sh/awk script that turns it into each tool's format
  using the templates in `formats/` (fish, tmux, sh, css). The output in
  `out/` is committed, so nothing needs `render` at runtime. After editing the
  palette or a template, run `config/palette/render`; `render --check` fails
  if `out/` is stale. To support another tool, add `formats/<name>.tmpl`
  (header comment in `render` explains the format).
- `ghostty`: `keybinds` is pulled in from `config` and unbinds Ghostty's
  split/tab keys.
- `hammerspoon`: window focus and the Cmd+Return swallow. `install.sh` points
  Hammerspoon at this directory.
- `karabiner`: Caps Lock to Ctrl and the Aero 75 device entry. Karabiner
  rewrites `karabiner.json` itself, so expect small diffs.
- `git`: aliases and defaults (`push.autoSetupRemote`, `pull.rebase`,
  `fetch.prune`, `rebase.autoSquash`, `rerere`, histogram diffs, `zdiff3`
  conflict markers, which need git 2.35+).
  [delta](https://github.com/dandavison/delta) is the pager and the `add -p`
  filter when it is installed (`brew install git-delta`); without it git falls
  back to `less`. Identity, 1Password SSH signing, credentials and per-directory identities (`includeIf`) live in
  `~/.config/local/git/config`, included last; see `config.local.example`.
  The old `config.local` is still read. Keep `~/.gitconfig` absent: git
  reads it too, so it would silently add to these settings.
- `claude-mods`: a local Claude Code plugin marketplace (`xiiisins-mods`).
  Claude Code keeps plugins in `~/.claude`, so linking this package also
  runs `claude plugin marketplace add` and `claude plugin install` for it
  (needs `claude` on the PATH, and a fresh link; otherwise run the same two
  commands by hand). `usage-band` draws context, rate-limit and cost bars
  above the prompt in the palette colours. `ship` adds `/ship:ship`, the
  shipping routine from `CLAUDE.md` (gitleaks, branch, PR, merge, branch and
  worktree cleanup); only typing it runs it. The installed copy is a snapshot:
  after editing, `claude plugin update usage-band@xiiisins-mods` and restart.
  `usage-band/.claude-plugin/types/` (what `tsconfig.json` extends) is written by
  Claude Code and gitignores itself, so typechecking works only where Claude Code
  has generated it.
- `fastfetch`: `config.jsonc` with a one-colour logo in the palette blue and
  a trimmed module list (no kernel, display, font, cursor, IP, power adapter,
  window manager or locale). Terminal names the real terminal app even inside
  tmux, and Theme is the Ghostty theme.
- `zen`: `userChrome.css` (TokyoNight Moon, see Theming), `user.js` (an allowlist of the prefs I chose; Zen reapplies it on
  every start) and `zen-keyboard-shortcuts.json` (Zen rewrites it itself, so
  expect diffs). Zen keeps these in a per-machine profile, so linking the
  package also symlinks both files into the install's default profile (macOS
  only; restart Zen after). Never copy `prefs.js` in: it is ids, timestamps and
  migration state. Not tracked: sessions, containers, handlers, and the
  extensions themselves (reinstall by hand: uBlock Origin, Dark Reader,
  Tampermonkey, Tab Session Manager, BetterTTV, Proton VPN, a new tab URL
  extension).
- `btop`, `spicetify`: the TokyoNight Moon theme only; see Theming.
- `bat`: `config` (theme, style) and tokyonight.nvim's Moon `.tmTheme`. Linking
  runs `bat cache --build`; bat ignores a theme until the cache is rebuilt.
- `nvim`: LazyVim. The dashboard header is read from
  `~/.config/local/nvim/dashboard-header.txt` if it exists (see Not
  tracked), otherwise it is the built-in one.
- `lazygit`: renders diffs with delta when it is installed (`git.diffRenderers`).
- `teams`: [teams-cli](https://github.com/rvben/teams-cli), Microsoft Teams
  chats in the terminal. Only `build-themed` is tracked (see Theming);
  `config.toml` is written by `teams init` per machine.

## Theming

Everything uses **TokyoNight Moon** so tools match.

Credits: [Tokyo Night][tokyo-night] was created by enkia. The Moon variant
(one of the `night`, `storm`, `moon` and `day` styles) comes from
[folke/tokyonight.nvim][tokyonight-nvim] by Folke Lemaitre, whose extras also
supply the Ghostty theme.

[tokyo-night]: https://github.com/enkia/tokyo-night-vscode-theme
[tokyonight-nvim]: https://github.com/folke/tokyonight.nvim

- ghostty: `theme = "TokyoNight Moon"` (`config/ghostty/config`)
- nvim: `folke/tokyonight.nvim`, `style = "moon"`, transparent so the ghostty
  background shows through (`config/nvim/lua/plugins/colorscheme.lua`). In
  Lua, get colors from `require("tokyonight.colors").setup({ style = "moon" })`
  rather than hardcoding hex (see `config/nvim/lua/config/tabline.lua`,
  `sidebar.lua`).
- tmux: `theme.conf` and `statusline.conf` use `${TN_*}` variables (`${TN_BLUE}`,
  `${TN_BG_DARK}`, ...) from `palette/out/tokyonight-moon.tmux`, which
  `tmux.conf` sources first. tmux only expands them in double-quoted strings
  of files sourced after the palette, so new colours go in those files, not
  in `tmux.conf` itself. `notify.sh` reads `palette/out/tokyonight-moon.sh`
  (`$TN_BG`, `$TN_BG_RGB`, ...). Needs tmux 3.2+ (`%hidden`).
- zen: `config/zen/userChrome.css` imports `palette/out/tokyonight-moon.css`
  and sets Zen's primary colour and dark base from the palette (Zen derives
  the rest). It needs `toolkit.legacyUserProfileCustomizations.stylesheets`,
  which `user.js` turns on. Web content is not themed (Dark Reader does that).
  `install.sh` links both css files into the profile's `chrome/`.
- fish (tide, Rainbow style): `config/fish/conf.d/tide_theme.fish` sets the
  `tide_*` colours as globals from `palette/out/tokyonight-moon.fish`. They
  override the stock values in `tide-settings.fish`, so `tide configure` plus
  regenerating that file does not undo the theme.
- fish syntax highlighting: `conf.d/fish_theme.fish` sets `fish_color_*` and
  `fish_pager_color_*` from the palette. It must load after
  `fish_frozen_theme.fish` (fish's stock colours), which its name does.
- fzf and eza: `conf.d/tool_theme.fish` sets `FZF_DEFAULT_OPTS` (`--color`
  only) and `EZA_COLORS`; the palette's fish output has `tn_<name>_rgb` for
  the SGR codes.
- lazygit: `gui.theme` in `config/lazygit/config.yml`, with hex literals
  (lazygit has no variables).
- delta (git and lazygit diffs): the `[delta]` section of `config/git/config`,
  hex literals. The diff backgrounds come from tokyonight.nvim's delta extra,
  since the palette has no blended colours; line numbers and headers use the
  palette. Syntax colours are bat's default theme (bat has no TokyoNight).
- bat: `config/bat/themes/tokyonight_moon.tmTheme` (the sublime extra from
  tokyonight.nvim), selected in `config/bat/config`. fzf.fish file previews
  use it through `fzf_preview_file_cmd` in `config.fish`.
- btop: `config/btop/themes/tokyonight-moon.theme`. `btop.conf` is untracked
  (btop rewrites it), so pick the theme once in btop (`esc`, Options, Color
  theme).
- teams-cli: no theme setting (its TUI colours are `Color::Rgb` literals), so
  `config/teams/build-themed [version]` clones a release, swaps each colour
  for its palette value from `palette/out/tokyonight-moon.sh` and installs it
  with cargo (`brew install rust`) into `~/.local/bin`, in place of the pipx
  install. Re-run it after each teams-cli release; it stops when upstream
  adds or changes a colour, so extend its map then.
- Obsidian: `render` writes `out/tokyonight-moon-obsidian.css`, a
  self-contained snippet. `./install.sh hooks palette` copies it into the
  `.obsidian/snippets/` of every vault Obsidian lists (macOS, needs `jq`);
  copied rather than linked so iCloud syncs it. Enable it once under Settings,
  Appearance, CSS snippets. Re-run the hook after changing the palette.
- Spotify: Spicetify (`brew install spicetify-cli`) with
  `config/spicetify/Themes/tokyonight-moon` (hex literals, Spicetify has no
  variables). `config-xpui.ini` is untracked (Spicetify rewrites it). Once:
  `spicetify config current_theme tokyonight-moon color_scheme moon`, then
  `spicetify backup apply`; after a Spotify update, `spicetify restore backup
  apply`. It patches the Spotify app, which Spotify's terms do not allow.
- Discord: Vesktop (`brew install --cask vesktop`, a Vencord client) with
  `render`'s `out/tokyonight-moon-discord.theme.css`. `./install.sh hooks
  palette` links it into Vesktop's themes folder; enable it under Settings,
  Themes. Discord renames its CSS variables now and then, so both old and new
  names are set; if something is off after an update, inspect it with
  Vesktop's devtools and fix `formats/discord.tmpl`. Third-party clients are
  against Discord's terms.
- Not themed on purpose: the native macOS apps (Mail, Calendar, WhatsApp),
  which only follow the system accent and wallpaper.

The palette table below mirrors `config/palette/tokyonight-moon.palette`,
which is the source of truth.

### Palette

| Name         | Hex       | Typical use                     |
| ------------ | --------- | ------------------------------- |
| bg           | `#222436` | main background                 |
| bg_dark      | `#1e2030` | status bar, sidebars            |
| bg_highlight | `#2f334d` | pane borders, subtle highlight  |
| fg           | `#c8d3f5` | main text                       |
| fg_dark      | `#828bb8` | status text, inactive items     |
| comment      | `#636da6` | comments, muted text            |
| blue         | `#82aaff` | primary accent, active border   |
| cyan         | `#86e1fc` | window index                    |
| green        | `#c3e88d` |                                 |
| magenta      | `#c099ff` |                                 |
| orange       | `#ff966c` | resize mode, active pane number |
| red          | `#ff757f` |                                 |
| yellow       | `#ffc777` |                                 |

Extra values in the palette file that are not in the base palette (used by tmux and fzf):

| Hex       | Use                                                |
| --------- | -------------------------------------------------- |
| `#3b4261` | status segment background (tokyonight `fg_gutter`) |
| `#2d3f76` | copy-mode selection background                     |
| `#6c77a6` | dimmed text of inactive panes                      |
| `#000000` | message "notch" background                         |

## Not tracked, on purpose

- `fish/fish_variables`: universal variables, including tide's prompt
  caches. The tide settings are exported to `fish/tide-settings.fish`; after
  changing the prompt with `tide configure`, regenerate it:

  ```sh
  fish -c 'for v in (set -U --names | string match -r "^tide_\\S+" | sort)
    echo set -U $v (string escape -- $$v)
  end' > config/fish/tide-settings.fish
  ```

- fisher-installed plugin files (tide, fzf.fish, nvm.fish, fisher): listed
  in `.gitignore`, restored by `fisher update`.
- Symlinks into other repos: carried across on first link; list them in
  `.git/info/exclude` to keep them out of `git status`.
- `tmux/plugins/`, `karabiner/automatic_backups/`: third-party or generated.
- `~/.config/local/<tool>/`: per-machine overrides that should not be in a
  public repo: `fish/config.fish`, `git/config` (identity, signing,
  credentials), `tmux/tmux.conf` (sourced before tpm runs, so it can add
  `@plugin` lines), `ghostty/config` (loaded after the tracked config, so it
  wins), `nvim/dashboard-header.txt` (e.g. a work banner) and
  `hammerspoon/init.lua` (returns a settings table, e.g.
  `{ window_focus = false }` where a window manager owns Cmd+Ctrl+h/j/k/l).
  For ssh, keep per-host files in `ssh/` and add `Include ~/.config/local/ssh/*` to
  `~/.ssh/config` (not tracked); `fzf_ssh_host` follows the Include. It is
  not a package, so `install.sh` never links or backs it up; create it by
  hand. `fish/config-local.fish` and `git/config.local` in the repo are the
  old places, still read and ignored until every machine has moved.
- Anything with credentials or app state (`gh`, `op`, `1Password`, `rclone`,
  `envman`, `raycast`, ...).

## Adding a package

1. Copy it to `config/<name>/` and add anything machine-local to
   `.gitignore`.
2. Add the name to `packages` in `install.sh`. If it is OS-specific, add it
   to `only_on`; if it has machine-local files, add them to `local_paths`.
