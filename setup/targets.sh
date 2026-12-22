# Single source of truth for the delta model.
#
# Two lanes, chosen by who owns the live file.
#
# HOOKS -- files Omarchy owns and rewrites. We leave them stock and append one
# managed block holding a single include that points back into this repo.
#
#   <target file>|<comment style>|<repo-relative file to include>
#
# Styles:
#   sh   -> `#`  comments, `source "<path>"`
#   tmux -> `#`  comments, `source-file "<path>"`
#   lua  -> `--` comments, `dofile("<path>")`
#   ini  -> `#`  comments, `[main]` + `include=<path>` (foot)
#   xcompose -> `#` comments, `include "<path>"` (X Compose)
#   toml -> `#`  comments, the payload's text itself, at the top (herdr)
#   claude -> JSON, no comments: the payload's hook entries, merged into the
#            file's "hooks" key, each command marked `# omarchy-dotfiles`
#            (Claude Code)
#
# The block is appended last, so an include that reassigns a setting the stock
# file above it already set wins. That is how nvim/options.lua overrides
# Omarchy's relativenumber.
#
# toml is the exception on both counts. TOML has no include, so the block holds
# a copy of the payload, and install.sh must re-run after editing it. And it
# goes first, because a key appended after the stock tables would land inside
# the last of them. A toml block cannot override anything either -- TOML
# rejects a key set twice -- so it may only add settings the stock file leaves
# unset. install.sh refuses to write a result that is not exactly stock plus
# the payload.
#
# LINKS -- files and directories Omarchy never writes. The live path becomes a
# symlink into this repo, so no drift is possible: the live file *is* the repo
# file. Prefer this lane; it needs no repair after an update.
#
#   <target path>|<repo-relative file or directory>
#
# Do not link a path Omarchy migrates -- a migration `mv`s over its target and
# would replace the link with a regular file. Whole directories are safe to
# link only when Omarchy owns nothing inside them.

HOOKS=(
  "$HOME/.bashrc|sh|shell/bashrc"
  "$HOME/.config/tmux/tmux.conf|tmux|tmux/tmux.conf"
  "$HOME/.config/nvim/lua/config/options.lua|lua|nvim/options.lua"
  "$HOME/.config/hypr/hyprland.lua|lua|hypr/hyprland.lua"
  "$HOME/.config/hypr/bindings.lua|lua|hypr/bindings.lua"
  "$HOME/.config/hypr/input.lua|lua|hypr/input.lua"
  "$HOME/.config/hypr/looknfeel.lua|lua|hypr/looknfeel.lua"
  "$HOME/.config/foot/foot.ini|ini|foot/foot.ini"

  # Omarchy only seeds this one (migration 1786273938), but omarchy-refresh-herdr
  # and `omarchy refresh config` cp the stock file over it, so it is a hook.
  "$HOME/.config/herdr/config.toml|toml|herdr/config.toml"

  # A hook, not a link, though it was a link until a fresh 4.0.2 machine said
  # otherwise. install/user/xcompose.sh does `tee ~/.XCompose` during the
  # Omarchy install, writing an emoji include plus <space> <n>/<e> identity
  # expansions from the installer's own answers -- so on every new machine this
  # file exists and is Omarchy's, and the LINKS lane reported a CONFLICT
  # forever. It only ever worked here because that tee runs at install and not
  # on update, so an existing symlink survived and hid the problem.
  #
  # Appending is exactly right rather than merely tolerable: our block lands
  # below Omarchy's, and a later Compose definition wins, so our <space> <n>
  # overrides theirs. Verified -- `xkbcli compile-compose` on the hooked shape
  # exits 0 with no warnings, and dumping the table shows <space> <n> resolving
  # to ours, not the value Omarchy wrote.
  "$HOME/.XCompose|xcompose|xcompose/XCompose"

  # A ding from claude/ding when Claude Code finishes a turn or stops to ask
  # something: a question, a plan to approve, a permission prompt. Not
  # Omarchy's file but Claude Code's own, which it rewrites, and which holds
  # this machine's settings besides -- the same reasons to hook rather than
  # link. Omarchy installs Claude Code (through mise) but never writes here.
  #
  # Claude Code watches the file, so a running session picks the hooks up
  # without a restart. A machine where it never ran gets a settings.json
  # holding only these, which Claude Code then adds its own settings to.
  #
  # idle_prompt is left out of the Notification matcher on purpose: it fires
  # a minute after a turn ends with nothing typed, which is a second ding for
  # the Stop that already dinged.
  "$HOME/.claude/settings.json|claude|claude/hooks.json"
)

LINKS=(
  # Entirely ours: Omarchy ships no nvim-chad and never looks at it.
  "$HOME/.config/nvim-chad|nvim-chad"

  # Additions to Omarchy's LazyVim. lazy.nvim imports every file under
  # lua/plugins/, and Omarchy's migrations only ever touch files it shipped
  # (options.lua, remote_clipboard.lua, theme.lua), so dropping new files in
  # beside them is safe -- link the files, never the directory.
  "$HOME/.config/nvim/lua/plugins/hypr-nav.lua|nvim/plugins/hypr-nav.lua"
  "$HOME/.config/nvim/lua/plugins/telescope-find-all.lua|nvim/plugins/telescope-find-all.lua"


  # Gmail over IMAP for scripting, plus the helper that reads it. Omarchy
  # ships nothing under ~/.config/himalaya, and ~/.local/bin is already on the
  # session PATH for hypr-nav's sake. No secret is tracked: the config fetches
  # the app password from gnome-keyring at run time.
  "$HOME/.config/himalaya/config.toml|himalaya/config.toml"
  "$HOME/.local/bin/msgs|bin/msgs"
  "$HOME/.local/bin/msg-code|bin/msg-code"
  "$HOME/.local/bin/msg-peek|bin/msg-peek"
  "$HOME/.local/bin/msg-otp|bin/msg-otp"

  # Slack, which is the only thing on the SUPER+SHIFT row that has to be
  # installed rather than just launched -- it is a native app, and
  # slack-desktop is AUR-only. bin/slack-launch does what
  # omarchy-launch-spotify does for Spotify: focus, else launch, else offer to
  # install it in a floating terminal. It is not in PACKAGES because that lane
  # is pacman-only, and because Slack is wanted on demand, not on every
  # machine install.sh sets up.
  #
  # The .desktop shadows /usr/share/applications/slack.desktop from the AUR
  # package, adding --enable-wayland-ime so the Compose key works inside
  # Slack. Omarchy writes nothing at this path, so a link is safe.
  "$HOME/.local/bin/slack-launch|bin/slack-launch"
  "$HOME/.local/share/applications/slack.desktop|slack/slack.desktop"

  # SUPER+SHIFT+Y: back to the YouTube on either screen's workspace 6, or a
  # new one when there is none there or you are already on a 6.
  "$HOME/.local/bin/youtube-launch|bin/youtube-launch"

  # SUPER+ALT+P: play or pause YouTube from any workspace, resuming the video
  # it paused even with others open.
  "$HOME/.local/bin/youtube-toggle|bin/youtube-toggle"

  # The Copilot key as an Alt is in SYSTEM below, not here: it is the one
  # remapping that needs root.

  # Custom xkb options, selected by hypr/input.lua. libxkbcommon searches
  # ~/.config/xkb before the system tree, which is how these work without root.
  # Omarchy puts nothing here, so the whole directory is safe to link.
  "$HOME/.config/xkb|xkb"

  # SUPER+RETURN over a file manager: a terminal in the folder that window is
  # showing, with the selected file pre-typed. Two halves, because Nautilus
  # publishes its location nowhere a keybinding can reach -- the extension
  # records it from in-process, the script reads the record.
  #
  # The extension dir is shared, not ours: Omarchy ships defaults for it in
  # default/nautilus-python/extensions and two of them (localsend.py,
  # transcode.py) are already installed here. So link the file, never the
  # directory -- the same call as nvim/plugins/*.lua above.
  #
  # nautilus-python needs no PACKAGES entry: it is on Omarchy's own base list,
  # right below nautilus itself. Nautilus loads extensions at startup though,
  # so the first install of this needs one `nautilus -q` to take effect.
  "$HOME/.local/share/nautilus-python/extensions/term-here.py|nautilus/term-here.py"
  "$HOME/.local/bin/term-here|bin/term-here"

  # The same question asked of tmux, which omarchy-cmd-terminal-cwd cannot see
  # into: the child of a terminal running tmux is the tmux client, not a shell,
  # so its reading is discarded and the answer falls back to $HOME.
  # bin/tmux-cwd asks the tmux server instead, and both keys consult it first
  # -- SUPER+RETURN through term-here, SUPER+SHIFT+F through files-here, which
  # exists only because tmux is more than Omarchy's own launcher can answer.
  #
  # tmux needs no PACKAGES entry: it is on Omarchy's own base list, and
  # bin/tmux-cwd is a no-op on a machine without it (no socket directory, so
  # nothing to scan, so the answer is Omarchy's).
  "$HOME/.local/bin/tmux-cwd|bin/tmux-cwd"
  "$HOME/.local/bin/files-here|bin/files-here"

  # SUPER+I: the same question those two keys ask themselves, answered in a
  # toast instead of a window. It resolves no directory of its own -- term-here
  # and files-here each take --print -- so there is no third copy of the logic
  # to drift from the two that matter. The one thing it reads itself is imv's
  # image path, a question neither launch key asks.
  "$HOME/.local/bin/peek-here|bin/peek-here"

  # SUPER+SHIFT+I: the clipboard's image saved where SUPER+I points, under a
  # name asked for in Omarchy's input popup, and its path left on the clipboard.
  # The directory comes from the same --print. imagemagick, for a name with
  # another image's extension, needs no PACKAGES entry: it is on Omarchy's own
  # base list.
  "$HOME/.local/bin/paste-here|bin/paste-here"

  # When to walk out the door: the next buses, the next trains, or the two
  # chained into the one time that matters. Which ones is `commute` in env.yaml.
  #
  # Three names, one file. leave-bus and leave-train are symlinks to leave in
  # the repo, and the tool picks its behaviour from the name it was called as.
  # Three copies of the same SIRI parsing and the same GraphQL would be three
  # places for the timetable handling to drift apart; argv[0] is the cheapest
  # way to avoid that without inventing an importable library under bin/,
  # which nothing else here does. A link to a link resolves fine.
  #
  # No PACKAGES entry: stdlib Python only, and python is already listed there
  # for msg-code's sake. Neither upstream needs a key -- transport.tallinn.ee
  # serves the SIRI feed as plain CSV and api.peatus.ee its GraphQL open.
  "$HOME/.local/bin/leave|bin/leave"
  "$HOME/.local/bin/leave-bus|bin/leave-bus"
  "$HOME/.local/bin/leave-train|bin/leave-train"

  # The floating-window front end for it, bound to SUPER+ALT+L. A separate
  # script rather than a longer bind string because the binding needs a
  # terminal that stays open: `leave` prints and exits, so a bare -e leave
  # would flash a window and close it.
  "$HOME/.local/bin/leave-peek|bin/leave-peek"

  # Spelling and meaning of a word, in English and Estonian whichever
  # language it is in. word does the lookup and renders the page itself, in
  # the theme's terminal colours; word-peek, bound to SUPER+ALT+D (English)
  # and SUPER+ALT+SHIFT+D (Estonian), asks for the word in Omarchy's text
  # popup and shows the page in a scratchpad window, in less.
  #
  # No PACKAGES entry: stdlib Python like leave, and word-peek needs only
  # omarchy-menu-input, jq, notify-send, less, foot (whose key binding is
  # the window's p, for pronunciation), mpv, curl and imv (the picture),
  # which Omarchy ships. No secrets either -- every source it reads
  # (Google's Translate-extension endpoint, dictionaryapi.dev, Sõnaveeb,
  # arhiiv.eki.ee, TartuNLP, Datamuse, Wikipedia) is open.
  # The Claude fallback uses the claude CLI's own login, so on a machine
  # without one the page simply has no Claude section.
  "$HOME/.local/bin/word|bin/word"
  "$HOME/.local/bin/word-peek|bin/word-peek"

  # The workspace indicators in the bar, with the focused monitor's marker in
  # the theme accent. A clone of Omarchy's omarchy.workspaces, which is how the
  # shell wants built-in widgets customised -- the packaged copy under
  # $OMARCHY_PATH/shell/plugins is never to be edited, and a user plugin cannot
  # shadow a built-in id (omarchy-plugin-catalog does `unique_by(.id)` over
  # built-ins first, so the packaged one would win and ours be ignored). Hence
  # the new id.
  #
  # ~/.config/omarchy/plugins is the user plugin dir and Omarchy writes nothing
  # into it, so the whole directory is safe to link. omarchy-plugin-catalog
  # walks it with `find -L`, so it follows the link.
  #
  # The other half of this cannot be tracked: the bar layout in
  # ~/.config/omarchy/shell.json has to name alari.workspaces instead of
  # omarchy.workspaces, and shell.json is Omarchy-owned JSON with no include
  # mechanism, so it stays drift -- as it already is for the clock and
  # omalink.phone. `omarchy refresh shell` resets it, and the bar then falls
  # back to the packaged widget. Put it back with:
  #   omarchy-plugin-enable alari.workspaces
  "$HOME/.config/omarchy/plugins/alari.workspaces|omarchy-shell/workspaces"

  # Cloud accounts from env.yaml: switch this terminal to one (the shell
  # functions in shell/bashrc wrap the first two), the credential_process the
  # generated AWS profiles call, the command for env.yaml itself, and the two
  # that add an AWS account or an Azure subscription to it. All ours alone.
  # See lib/cloud.sh and lib/env.sh.
  "$HOME/.local/bin/aws-select|bin/aws-select"
  "$HOME/.local/bin/az-select|bin/az-select"
  "$HOME/.local/bin/aws-add|bin/aws-add"
  "$HOME/.local/bin/aws-guard|bin/aws-guard"
  "$HOME/.local/bin/az-guard|bin/az-guard"
  "$HOME/.local/bin/cloud-load|bin/cloud-load"
  "$HOME/.local/bin/az-add|bin/az-add"
  "$HOME/.local/bin/aws-env-credentials|bin/aws-env-credentials"
  "$HOME/.local/bin/env-secrets|bin/env-secrets"

  # Behind bwu, the shell function in shell/bashrc: the Bitwarden accounts'
  # session keys, the vaults' encrypted cache with the fzf picker of `bwu
  # get`, `bwu move`, `bwu access` and `bwu collection`. All five source
  # lib/bw.sh.
  "$HOME/.local/bin/bw-session|bin/bw-session"
  "$HOME/.local/bin/bw-vault|bin/bw-vault"
  "$HOME/.local/bin/bw-move|bin/bw-move"
  "$HOME/.local/bin/bw-access|bin/bw-access"
  "$HOME/.local/bin/bw-collection|bin/bw-collection"

  # Docker without root, so nobody needs the docker group, which is root
  # without a password. The unit says more; the second link is what
  # `systemctl --user enable` would make.
  "$HOME/.local/bin/dockerd-rootless.sh|docker/dockerd-rootless.sh"
  "$HOME/.config/systemd/user/docker-rootless.service|systemd/docker-rootless.service"
  "$HOME/.config/systemd/user/default.target.wants/docker-rootless.service|systemd/docker-rootless.service"
)

# The pre-commit hook that keeps env.yaml out of the history and
# env.example.yaml in step with it. Only in a real checkout: a copy without
# .git would otherwise get one made for the link to live in.
if [[ -d $DOTFILES/.git ]]; then
  LINKS+=("$DOTFILES/.git/hooks/pre-commit|git-hooks/pre-commit")
fi

# SYSTEM -- files outside $HOME, for root to run or read. Copied, owned by
# root, never linked: root must not run a file the user can edit, or anything
# running as the user could edit its way to whatever that file is trusted with.
#
#   <target path>|<repo-relative file>|<mode>
#
# Copying needs sudo, so this lane depends on who runs install.sh, as PACKAGES
# does. By hand it copies whatever differs from the repo. From the post-update
# hook it only warns. An edit to one of these payloads therefore reaches the
# machine only when install.sh is next run by hand, and doctor.sh reports the
# copy STALE until then.
#
# After a copy, install.sh reloads what reads these files -- systemd for
# units, udev for rules -- and restarts every service listed here, since its
# script is a file here too. A listed service that has failed is restarted as
# well, which is the repair for one that gave up.
#
# The Copilot key as an Alt, the one remapping that could not be done in xkb.
# That key sends no keycode of its own: its firmware holds LEFTMETA+LEFTSHIFT+F23
# down for as long as the key is, which is why Omarchy can bind it as
# `SUPER + SHIFT + code:201`. xkb rewrites keysyms one key at a time and cannot
# cancel the two modifiers riding along, so this lives a level lower:
# bin/copilot-alt grabs the internal keyboard, re-emits it through uinput, and
# turns the chord into a plain held LEFTALT. Grabbing a keyboard is what root is
# needed for, as the unit explains. The udev rule is what starts the service, so
# installing it is what turns the key on. No PACKAGES entry: the script is
# stdlib Python, and python is listed there already, for msg-code.
#
# cloud-key holds the keys of guarded cloud accounts, and is run through sudo:
# a copy the user could edit would hand over whatever it was asked to keep.
SYSTEM=(
  "/usr/local/bin/cloud-key|bin/cloud-key|755"
  "/usr/local/bin/copilot-alt|bin/copilot-alt|755"
  "/etc/systemd/system/copilot-alt.service|systemd/copilot-alt.service|644"
  "/etc/udev/rules.d/70-copilot-alt.rules|udev/70-copilot-alt.rules|644"
)

# RETIRED -- links an earlier LINKS made, which install.sh takes away again. A
# link is removed only while it still points into this repo: anything else at
# that path is not ours to delete, and is reported instead. A retired user
# unit is stopped first, then forgotten by the user's systemd.
#
#   <target path>
#
# The Copilot key's user service, from before it moved to SYSTEM. These three
# links ran it at every login -- where it could no longer open the keyboard,
# and restarted every five seconds for weeks.
RETIRED=(
  "$HOME/.config/systemd/user/default.target.wants/copilot-alt.service"
  "$HOME/.config/systemd/user/copilot-alt.service"
  "$HOME/.local/bin/copilot-alt"
)

# SEEDS -- machine-local files this repo deliberately does not own. install.sh
# copies the template in when the target is missing and never touches it again,
# so the copy can hold whatever should not be committed. This repo is public.
#
#   <target file>|<repo-relative template>
SEEDS=(
  # Compose expansions with personal details in them. xcompose/XCompose ends
  # with an include of this file.
  "$HOME/.XCompose.local|xcompose/XCompose.local.seed"
)

# BUILDS -- source we compile. Neither lane above fits: the repo tracks source,
# but what the system needs is a binary, and a binary is a build artifact rather
# than config (hence the .gitignore entries).
#
#   <repo-relative source dir>|<installed artifact>
#
# The source dir must hold a Makefile with an `install` target that honours
# PREFIX. install.sh rebuilds only when the installed artifact is not already a
# build of the current source -- decided by content hash, not mtime; see the
# BUILDS section of lib.sh.
BUILDS=(
  "hypr-nav|$HOME/.local/bin/hypr-nav"
)

# PACKAGES -- commands our own tools need, or that you want on every machine,
# that a stock Omarchy does not ship.
#
#   <command>|<pacman package>|<what stops working without it>[|<version prefix>]
#
# The optional fourth field is what `<command> --version` must start with.
# Without it any command of that name will do -- which is wrong for aws, where
# AWS CLI v1 answers to the same name and is not what aws-select is built on.
#
# Installed by install.sh when it is run by hand, in one `omarchy-pkg-add`
# that asks for the sudo password if it needs it. Run from the post-update hook
# it only warns, because a password prompt there would hang an `omarchy
# update`. doctor.sh lists anything still missing.
#
# Mostly what a stock Omarchy lacks. Verified against
# /usr/share/omarchy/install/*.packages and pactree: less, wl-clipboard and
# xdg-terminal-exec are on Omarchy's own base list, gawk comes with Arch's
# `base`, and make/gcc come with base-devel, which Omarchy installs. jq and fzf
# are on that base list too, but listed anyway: wanted on every machine, and
# bwu is built on both, so a later Omarchy that dropped them would be noticed.
#
# python is NOT one of those, which this list previously implied by omission.
# It is not in `base`; it arrives only as a transitive dependency of
# base-devel (via debugedit and gdb), and msg-code has a python3 shebang -- so
# --code and the SUPER+ALT+CTRL+M binding both rest on it. Too thin a thread
# to leave undeclared.
#
# kdeconnect is a genuine optional: without it msgs still reads mail and only
# the SMS half steps aside, with a warning. It is listed because the SMS half
# is part of the tool now, not a nicety. busctl needs no entry -- it ships
# with systemd.
PACKAGES=(
  "himalaya|himalaya|msgs and friends -- the mail half of the message stack"
  "python3|python|msg-code, so --code and msg-otp find one-time codes"
  "kdeconnect-cli|kdeconnect|msgs --sms -- the SMS half, read over DBus"

  # Cloud accounts. Both CLIs from Arch's own repos rather than the vendors'
  # installers, so they update with `omarchy update` like everything else --
  # usually within weeks of a release. sops and age are what env.yaml is
  # encrypted with; yq reads its structure (lib/env.sh).
  "aws|aws-cli-v2|aws-select, and every AWS profile generated from env.yaml|aws-cli/2."
  "az|azure-cli|az-select"
  "sops|sops|env.yaml, which is encrypted -- and so everything that reads it"
  "age-keygen|age|env-secrets, which keeps env.yaml's age key"
  "yq|go-yq|env-secrets check and the pre-commit hook"

  # What Docker without root runs on: the user namespace, and its network.
  "rootlesskit|rootlesskit|docker-rootless.service, Docker without the docker group"
  "slirp4netns|slirp4netns|docker-rootless.service, its containers' network"

  # Tools for you rather than for this repo's scripts, wanted on every machine.
  # In Arch's own repos, so they update with `omarchy update` like the rest.
  "bw|bitwarden-cli|you -- the Bitwarden vault from a terminal"
  "jq|jq|you, and bwu, aws-add, az-add and the cloud scripts"
  "fzf|fzf|you, and bwu get's picker"
)

# The Bitwarden server bw talks to: the EU cloud, not bw's own default,
# bitwarden.com, where an EU account does not exist. install.sh sets it with
# `bw config server`, which bw only allows while logged out -- so a bw logged
# in somewhere else is reported, never logged out.
BITWARDEN_SERVER=https://vault.bitwarden.eu

# REPLACED -- installed packages that must go before a PACKAGES entry can come
# in, because the two conflict.
#
#   <old package>|<new package>|<why>
#
# This cannot be left to omarchy-pkg-add. It installs with --noconfirm, and
# --noconfirm answers pacman's "Remove aws-cli? [y/N]" with its default, N, so
# the install fails on an unresolvable conflict. install.sh installs the new
# package in a transaction that also removes the old one, so a failed download
# leaves the old one where it was. Only a pacman-installed old package is
# handled; an aws v1 from pip or Amazon's bundled installer is reported,
# never deleted, like any file this repo does not recognise.
REPLACED=(
  "aws-cli|aws-cli-v2|AWS CLI v1; aws-select needs v2"
)

# RELEASES -- single-binary tools no Arch repo carries, downloaded from the
# project's own releases into ~/.local/bin.
#
#   <command>|<version>|<url>|<sha256, amd64>|<sha256, arm64>|<what it is for>
#
# {version} and {arch} in the URL are filled in, arch being amd64 or arm64.
#
# Pinned to a version, and to the SHA-256 of each architecture's file, both
# checked in here: install.sh installs that file and no other. A checksum
# fetched from the same release would only catch a broken download -- whoever
# could swap the binary could swap the checksum beside it -- so the hash in
# this file is the one that counts. Upgrading is a deliberate edit: the new
# version and its hashes, from that release's checksums.txt, after a look at
# what changed.
#
# install.sh records the hash of every file it installs, and replaces only a
# file that still has one of them -- an older pin. A file of that name it did
# not put there is reported, never overwritten. No sudo is needed, so the
# post-update hook installs these too, as it does FONTS.
#
# openobserve-cli is a third party's (AngelMsger, MIT), not OpenObserve's own:
# their o2 needs the Enterprise edition. npm has it too, but that package only
# downloads this same binary when it installs, checked against the release's
# own checksums.txt, and ties it to one Node version.
RELEASES=(
  "openobserve-cli|0.16.0|https://github.com/AngelMsger/openobserve-cli/releases/download/v{version}/openobserve-cli-linux-{arch}|b6dc112304fc4e5050206bb96c85a1e9eca0b18711f912a970ba0544eb68c202|80a83abd88d2401d09c01f23ff0b35a78ba413da75de50b6611204b83fdc93e8|you -- logs, metrics and traces in OpenObserve"
)

# FONTS -- families we ask for that Omarchy does not ship, installed per-user
# into ~/.local/share/fonts (fontconfig reads it via <dir prefix="xdg">fonts).
#
#   <fontconfig family>|<archive url>|<space-separated members to extract>
#
# Per-user and not `pacman -S` on purpose. The Arch package carrying these
# faces, ttf-jetbrains-mono-nerd, Conflicts With ttf-jetbrains-mono-nerd-basic
# -- which the `omarchy` package itself depends on, by that exact name. So
# installing it would force omarchy's dependency to be broken, to gain 232MB
# of faces for the sake of four. Unpacking what we need into $HOME leaves
# pacman's world untouched and needs no root.
#
# The URL is pinned to a release rather than "latest" so every machine gets
# the same faces. Members are listed exactly, not globbed: the archive holds
# 16 weights of this family alone and a terminal wants four.
FONTS=(
  "JetBrainsMonoNL Nerd Font Mono|https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/JetBrainsMono.tar.xz|JetBrainsMonoNLNerdFontMono-Regular.ttf JetBrainsMonoNLNerdFontMono-Bold.ttf JetBrainsMonoNLNerdFontMono-Italic.ttf JetBrainsMonoNLNerdFontMono-BoldItalic.ttf"
)

# WEBAPPS -- sites we want in the app launcher as their own windows, rather
# than as a tab in the browser.
#
#   <name>|<url>|<icon name already on the system, or an https URL>
#
# Declared, not tracked. A .desktop file for a web app is six lines of
# boilerplate wrapped around this triple, so install.sh writes it -- and
# writing it from one declaration is the point: the launcher entry and the
# keybinding in hypr/bindings.lua would otherwise each carry their own copy of
# the URL and be free to disagree.
#
# The icon is why this is not a LINKS lane. It is a third-party logo and this
# repo is public, so the URL is pinned and fetched into
# ~/.local/share/icons on first install -- the same trade FONTS makes, for the
# same reason. A bare name instead of a URL resolves against the icon themes
# already installed, which is enough for anything Omarchy ships an icon for
# (`whatsapp`, say, from omarchy-settings).
#
# Icon URLs point at each vendor's own branding CDN where one exists, and at
# Google's favicon service otherwise, because both return a real PNG.
# Deliberately not each site's apple-touch-icon, which is what
# omarchy-webapp-install guesses first: facebook.com answers that with a WebP,
# and a WebP saved as "messenger.png" is a file the icon theme spec has no
# entry for, so the launcher tile silently comes up blank.
#
# Only web apps Omarchy does not already ship belong here. WhatsApp and the
# four Google entries arrive with `omarchy refresh applications`, and keeping
# our own copy of an Omarchy-owned file is the one thing this repo never does.
# slack.desktop stays out too: that one is a native app whose entry exists to
# carry Electron flags, not a web app.
WEBAPPS=(
  "Messenger|https://www.facebook.com/messages|https://www.google.com/s2/favicons?domain=messenger.com&sz=256"
  "Google Calendar|https://calendar.google.com/calendar|https://www.gstatic.com/images/branding/product/1x/calendar_512dp.png"
  "Monkeytype|https://monkeytype.com/|https://monkeytype.com/images/icons/general_icon_x512.png"
  "Superhands Team|https://team.superhands.ee/timesheet|https://team.superhands.ee/icon-512.png"
)
