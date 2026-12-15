-- Personal Hyprland keybindings.
--
-- Hooked into ~/.config/hypr/bindings.lua by setup/install.sh. Omarchy ships
-- that file as pure comments -- it is the designated place for personal
-- bindings -- so our block appends a dofile of this one.
--
-- `o` and `hl` are globals set up by Omarchy's bootstrap before this runs.

-- Alt+hjkl: one motion for vim splits, tmux panes, and Hyprland windows.
--
-- Hyprland has to own these keys rather than tmux or nvim, because it is the
-- only layer that sees the keypress first. hypr-nav then decides where the
-- motion belongs by inspecting the focused window: tmux with vim in the active
-- pane gets M-hjkl through send-keys; a bare vim with no tmux gets a real
-- ALT+hjkl through send_shortcut; either way vim calls back with --from-vim
-- once the cursor is at the edge of its splits. Failing all that it moves a
-- tmux pane, and failing that a Hyprland window.
--
-- Requires:
--   * the hypr-nav binary on PATH -- built and installed to ~/.local/bin by
--     setup/install.sh, which the uwsm session picks up via Omarchy's
--     default/bash/env-bootstrap.
--   * `set -g focus-events on` in tmux, which stock Omarchy already sets.
--     hypr-nav identifies the right tmux client by its "focused" flag, since
--     multi-window terminals share one PID across every window.
--   * nvim/plugins/hypr-nav.lua for the vim half of the hand-off.
--
-- No unbind needed: Omarchy's defaults leave ALT + hjkl free.
o.bind("ALT + H", "Navigate left", "hypr-nav l")
o.bind("ALT + J", "Navigate down", "hypr-nav d")
o.bind("ALT + K", "Navigate up", "hypr-nav u")
o.bind("ALT + L", "Navigate right", "hypr-nav r")

-- Alt+Shift+hjkl: move the focused window, as SUPER + SHIFT + arrows do.
--
-- The same dispatchers as Omarchy's own "Swap window ..." row in
-- default/hypr/bindings/tiling.lua, put on the motions above so moving a
-- window is the navigation chord plus Shift. Unlike navigation these go
-- straight to Hyprland, not through hypr-nav: they move Hyprland windows only,
-- never vim splits or tmux panes.
--
-- No unbind needed: ALT + SHIFT + hjkl is free in stock Omarchy, and nothing in
-- tmux, nvim or herdr here listens for it. Descriptions kept identical to the
-- stock bindings', as with SUPER + \ below.
o.bind("ALT + SHIFT + H", "Swap window to the left", hl.dsp.window.swap({ direction = "l" }))
o.bind("ALT + SHIFT + J", "Swap window down", hl.dsp.window.swap({ direction = "d" }))
o.bind("ALT + SHIFT + K", "Swap window up", hl.dsp.window.swap({ direction = "u" }))
o.bind("ALT + SHIFT + L", "Swap window to the right", hl.dsp.window.swap({ direction = "r" }))

-- SUPER + SHIFT + G: Gmail, in place of Omarchy's Signal.
--
-- The unbind is required, not tidiness. Omarchy binds this key in
-- default/hypr/bindings/applications.lua, and its o.bind() throws away the
-- handle hl.bind() returns -- so unlike Omarchy's own examples there is no
-- object here to call :set_enabled(false) on. Binding over it without the
-- unbind leaves *both* registered: `hyprctl binds` then lists Signal and
-- Gmail on SUPER+SHIFT+G, which is ambiguous at best.
--
-- Unbinding by key works because this file is dofile'd from the user's
-- bindings.lua, which Omarchy loads after its own defaults, so the key is
-- already taken by the time we get here.
--
-- `{ webapp = ..., focus = true }` is Omarchy's own vocabulary: it resolves
-- to `omarchy-launch-or-focus-webapp "Gmail" "<url>"`, so a second press
-- focuses the existing window instead of opening another.
hl.unbind("SUPER + SHIFT + G")
o.bind("SUPER + SHIFT + G", "Gmail", { webapp = "https://mail.google.com/", focus = true })

hl.unbind("SUPER + SHIFT + ALT + G")
o.bind("SUPER + SHIFT + ALT + G", "Git Tips", { webapp = "https://docs.google.com/spreadsheets/d/1snFfD7RkxRWWVQuMJsPj-uNLnqjtcJl2M1iIpA2ZyY0/edit?gid=0#gid=0", focus = true })

-- The same again on the L of the same row, for the Linux sheet.
--
-- No unbind here, unlike Git Tips directly above. SUPER+SHIFT+ALT+L is
-- untouched in stock Omarchy -- it is in neither `hyprctl binds` nor the
-- keybindings menu, and that row is busy enough to be worth checking: the
-- same modifiers carry A, B, E, F, G, M, X, TAB, comma and the arrows, but
-- not L. The check that would have mattered is for a keycode-spelled chord,
-- since a plain-keysym unbind does not match one; there are no keycode binds
-- in the tree at all, so there is nothing for L (code 46) to collide with.
--
-- The label is not decoration. `{ webapp = ... }` resolves to
-- omarchy-launch-or-focus-webapp "<label>" "<url>", so it is what Omarchy
-- matches on to raise the window that is already open rather than opening a
-- second one -- which is also why it has to stay distinct from "Git Tips".
o.bind("SUPER + SHIFT + ALT + L", "Linux Tips", { webapp = "https://docs.google.com/spreadsheets/d/1U6yDgIPKoSGDwnQcnE51ieKFwuWNnhHtCMVPlK8QzWk/edit?gid=0#gid=0", focus = true })
-- SUPER + ALT + M: the newest mail, in a floating window.
-- SUPER + ALT + CTRL + M: its login code, straight onto the clipboard.
--
-- Two shapes for two jobs. Reading wants a window you can scroll and dismiss;
-- grabbing a code wants no window at all, because you are mid-login in another
-- app and a window would steal the focus you are about to type into. So the
-- code path only ever raises toasts -- see bin/msg-otp.
--
-- The reader is a neovim buffer: --nvim, and the message opens in the editor
-- this machine already uses, with its search, its yanking and its way out --
-- ZZ or :wq. A pager would be one more set of keys to remember for the sake
-- of one window. msg-peek without the flag still uses less, so the script
-- keeps working anywhere the editor's config is not.
--
-- The window rule lives here rather than in a windows file because it is not
-- really a window rule: it is half of this binding. --app-id is what ties them
-- together, and it is a private id rather than the terminal's own, so the rule
-- cannot catch an ordinary terminal.
--
-- uwsm-app matches how Omarchy launches everything else, which keeps the
-- window in the right systemd scope rather than parented to Hyprland.
-- Opaque on purpose. Omarchy tags every window with default-opacity, which is
-- fine for a terminal you are typing in and wrong for one you are reading:
-- whatever sits behind shows through the message body.
o.window("^(msg-peek)$", {
  float = true,
  center = true,
  size = { 900, 720 },
  tag = "-default-opacity",
  opacity = "1.0 1.0",
})

o.bind("SUPER + ALT + M", "Latest message",
  "setsid uwsm-app -- xdg-terminal-exec --app-id=msg-peek --title=Messages -e msg-peek --nvim")
o.bind("SUPER + ALT + CTRL + M", "Copy login code", "msg-otp")

-- SUPER + ALT + L: when to leave for the Aegviidu train.
--
-- Same shape as SUPER + ALT + M above, and on purpose -- this is the other
-- thing you want answered without leaving what you are doing, so it gets the
-- same floating-window-and-a-pager treatment rather than a new idiom.
--
-- L was the only letter that fit. ALT+L is hypr-nav's "navigate right",
-- SUPER+L is Omarchy's workspace layout toggle and CTRL+SUPER+L locks the
-- screen, so SUPER+ALT+L is what was left, and it is the exact parallel of
-- the M row.
--
-- Omarchy 4.5 then took it too, for "Cycle workspace layout back" in
-- default/hypr/bindings/tiling.lua -- unbound below for the usual reason (see
-- the Gmail block). Nothing is lost: there are only three layouts, so SUPER+L
-- forward reaches every one.
--
-- Sized to the table rather than to the screen. It is 83 columns wide and
-- about twenty rows tall; msg-peek's 720 would nearly fill the laptop's 750
-- logical pixels for the sake of a lot of empty space. leave-peek passes
-- `less -S`, so if a longer stop name ever pushes past the width the rows
-- stay aligned and scroll sideways instead of wrapping.
--
-- For a different journey, bind another key to the same script with
-- arguments -- they pass straight through:
--   o.bind("SUPER + ALT + SHIFT + L", "Leave for Tartu",
--     "... -e leave-peek --to Tartu")
o.window("^(leave-peek)$", {
  float = true,
  center = true,
  size = { 900, 560 },
  tag = "-default-opacity",
  opacity = "1.0 1.0",
})

hl.unbind("SUPER + ALT + L")
o.bind("SUPER + ALT + L", "When to leave",
  "setsid uwsm-app -- xdg-terminal-exec --app-id=leave-peek --title=Leave -e leave-peek")

-- Window rules that open an app on workspace 5 or 6 of the screen in focus,
-- for the chat and break apps below.
--
-- Omarchy 4.5 gives every monitor its own workspaces 1-10, which Hyprland
-- numbers in a block of ten per monitor: the laptop 1-10, the next monitor
-- 11-20 (default/hypr/monitor-workspaces.lua). Super + 5 goes to the focused
-- monitor's 5. A window rule's `workspace` is Hyprland's own number, though,
-- so `workspace = "5"` meant the laptop's 5, and Hyprland created it on
-- whichever monitor had focus. Opened from the external monitor, Slack sat
-- there on a workspace from the laptop's block: that bar showed it as an
-- extra 5 after its own ten, where Omarchy lists an unplugged monitor's
-- workspaces, the laptop's bar lit its own 5 for a window on the other screen,
-- and the next config reload renumbered it into whichever of the external
-- monitor's ten was free.
--
-- So these rules name a slot, as Super + number does, and each points at that
-- slot of the focused monitor's block. They are pointed again when focus moves
-- to a monitor with another block. Rewriting a rule schedules a window state
-- refresh, and monitor.focused fires on every hop between screens, so they
-- are rewritten only when the block changes, as Omarchy's qconsole does with
-- its workspace rule.
local slot_rules = {}
local slot_base = 0 -- the laptop's block, until Hyprland has a monitor

local function write_slot_rule(i)
  hl.window_rule({
    name = "dotfiles-slot-" .. i,
    match = { class = slot_rules[i].class },
    workspace = tostring(slot_base + slot_rules[i].slot),
  })
end

local function slot_window(class, slot)
  slot_rules[#slot_rules + 1] = { class = class, slot = slot }
  write_slot_rule(#slot_rules)
end

-- monitor.focused hands over the monitor focus moved to. Asked for the active
-- monitor from inside it, Hyprland still answers with the one it left.
local function point_slot_rules(monitor)
  monitor = monitor or hl.get_active_monitor()
  if not monitor then
    return
  end

  local base = o.workspaces.workspace_id(monitor, 1) - 1
  if base == slot_base then
    return
  end

  slot_base = base
  for i = 1, #slot_rules do
    write_slot_rule(i)
  end
end

-- A config reload runs with a monitor in focus, so the rules start out on its
-- block.
point_slot_rules()
hl.on("monitor.focused", point_slot_rules)

-- SUPER + SHIFT + S: Slack, in place of Omarchy's Google Maps.
--
-- The unbind is required for the same reason as Gmail's above: Omarchy's
-- o.bind() drops the hl.bind() handle, so there is no object to disable and
-- binding over the key would leave both entries registered.
--
-- Goes through bin/slack-launch rather than launching a Desktop Entry ID,
-- because Slack is the only thing on this row that has to be *installed*: it
-- is a native app and slack-desktop is AUR-only. A VM install answered this
-- key with "slack does not exist" and left it there. The script is shaped like
-- omarchy-launch-spotify, which is what SUPER+SHIFT+M does: focus a window if
-- one is open, launch if the app is present, and otherwise ask -- with gum, in
-- a floating terminal, where sudo can also be answered.
--
-- The window match lives in that script and is still anchored to `^slack$`,
-- for the reason it always was: Slack puts "Slack" in its own window titles,
-- so an unanchored pattern matches any window merely *about* Slack -- a
-- browser tab, or a terminal with it in the prompt -- with no ordering
-- guarantee about which wins. The class is lowercase.
--
-- The flags still live in a Desktop Entry, now tracked as slack/slack.desktop
-- and linked over ~/.local/share/applications/slack.desktop, so a launch from
-- the app menu gets them too. --enable-wayland-ime is the load-bearing one:
-- without it the Compose key does nothing inside Slack. Contrary to what this
-- comment said before, --ozone-platform-hint=auto is not what keeps Electron
-- off XWayland -- Omarchy sets ELECTRON_OZONE_PLATFORM_HINT=wayland globally
-- in default/hypr/envs.lua, which is stronger.
hl.unbind("SUPER + SHIFT + S")
o.bind("SUPER + SHIFT + S", "Slack", "slack-launch")

-- Slack opens on the focused screen's 5, the chat corner, and focus follows
-- it there.
slot_window("^([Ss]lack)$", 5)

-- SUPER + SHIFT + W: WhatsApp, in place of Omarchy's Omawrite.
-- SUPER + SHIFT + Q: Messenger. Both open on the focused screen's 5, the
-- workspace Slack opens on.
--
-- Both need the unbind for the same reason as Gmail's and Slack's above:
-- Omarchy's o.bind() drops the hl.bind() handle, so there is no object to
-- disable and binding over the key would leave both entries registered. Q
-- was free until Omarchy 4.5 moved the calculator onto it from SUPER + CTRL +
-- Q; the calculator keeps XF86Calculator.
--
-- Matched on class rather than through `{ webapp = ..., focus = true }`. That
-- sugar hands the *description* to omarchy-launch-or-focus-webapp, which tests
-- it as `\b<pattern>\b`, case-insensitively, against class *and* title -- so
-- "WhatsApp" or "Messenger" would focus any window merely titled that, and a
-- browser tab on facebook.com/messages is exactly such a window. Spelling the
-- command out pins each key to the window Chromium actually creates.
--
-- The class comes from Chromium's --app=<url>: `chrome-<host>__<path>-Default`,
-- with "/" written as "_". Anchoring is left to the `\b` the helper adds; the
-- pattern stops before `-Default` so it survives a non-default profile.
hl.unbind("SUPER + SHIFT + W")
o.bind("SUPER + SHIFT + W", "WhatsApp",
  "omarchy-launch-or-focus-webapp 'chrome-web\\.whatsapp\\.com__' 'https://web.whatsapp.com/'")
hl.unbind("SUPER + SHIFT + Q")
o.bind("SUPER + SHIFT + Q", "Messenger",
  "omarchy-launch-or-focus-webapp 'chrome-www\\.facebook\\.com__messages' 'https://www.facebook.com/messages'")

-- Same two classes, as plain regexes this time -- window rules match on their
-- own, without the helper's `\b` wrapping.
--
-- slot_window (above Slack) gives each a `workspace` rule, Hyprland's "open
-- here". It is not `pin`, which means "show on every workspace". Deliberately
-- not silent: pressing the key should land you on the window, and silent would
-- open it out of sight on a workspace you are not looking at.
slot_window("^chrome-web\\.whatsapp\\.com__.*$", 5)
slot_window("^chrome-www\\.facebook\\.com__messages.*$", 5)

-- SUPER + SHIFT + C: Google Calendar, in place of Omarchy's HEY calendar.
--
-- Unbound first for the usual reason (see the Gmail block): Omarchy binds this
-- key to https://app.hey.com/calendar/weeks/ in
-- default/hypr/bindings/applications.lua and keeps no handle to disable.
--
-- Class-matched rather than by description, for the reason spelled out in the
-- WhatsApp block above -- "Calendar" is if anything a worse pattern than
-- "Messenger", since it turns up in the title of any mail or event page.
--
-- No workspace rule here, unlike WhatsApp and Messenger. Those are chat and
-- belong parked with Slack on 5; a calendar is something you glance at from
-- wherever you already are, and pinning it would drag you off the workspace
-- you were working on.
hl.unbind("SUPER + SHIFT + C")
o.bind("SUPER + SHIFT + C", "Google Calendar",
  "omarchy-launch-or-focus-webapp 'chrome-calendar\\.google\\.com__calendar' 'https://calendar.google.com/calendar'")

-- SUPER + SHIFT + T: the Superhands Team timesheet, T for timesheet.
--
-- Unbound first for the usual reason (see the Gmail block): Omarchy 4.5 put
-- "Activity" (btop) on this chord in default/hypr/bindings/utilities.lua.
-- Before that nothing sat on SUPER + SHIFT + T; T carries SUPER, SUPER + CTRL
-- and SUPER + CTRL + ALT upstream, SUPER + SHIFT + ALT is Monkeytype below,
-- and nothing reaches T (code 28) through a keycode-spelled bind.
--
-- Class-matched like Calendar above. The site titles its window "Superhands
-- team", so a description match would also focus a browser tab left open on it.
--
-- The pattern has to name the path, not stop at the host. The helper wraps it
-- in `\b`, and `ee__` runs straight into `timesheet` with no boundary between
-- them, so a host-only pattern never matches and every press opens a new window.
--
-- No workspace rule, for Calendar's reason: it is work, so it should open on
-- whichever workspace you are working on.
hl.unbind("SUPER + SHIFT + T")
o.bind("SUPER + SHIFT + T", "Superhands Team",
  "omarchy-launch-or-focus-webapp 'chrome-team\\.superhands\\.ee__timesheet' 'https://team.superhands.ee/timesheet'")

-- SUPER + E: the Superhands Team desktop app's action picker.
--
-- The app (superhands-team, from team.superhands.ee -> Apps; source in
-- superspot's apps/team/desktop) has one global key that opens a picker of
-- one-letter actions: S start, X stop, R resume, B back, 1-9 a pinned task.
-- On Wayland an app cannot grab a key for the whole desktop, so the
-- compositor binds it instead. `--picker` hands the press to the app that
-- is already running, and pressed again while the picker is in front it
-- puts the picker away. That makes this a toggle, as the app's own key is.
--
-- This takes the place of the app's default chord, Ctrl+Alt+Shift+Space,
-- which its README suggests binding here. The app chose that chord only
-- because shorter ones collide on other systems (on macOS). Its Settings
-- still shows that chord, with a Hyprland line to copy; neither is needed
-- with this bind.
--
-- No window rule: the picker is a fixed-size window, which Hyprland floats on
-- its own, and the app centres it on the focused monitor itself.
--
-- No unbind: plain SUPER + E is free in stock Omarchy. E carries SUPER + CTRL
-- ("Emojis"), SUPER + SHIFT ("Email") and SUPER + SHIFT + ALT ("New email"),
-- but not SUPER alone, and nothing reaches E (code 26) through a
-- keycode-spelled bind.
o.bind("SUPER + E", "Superhands Team picker", "superhands-team --picker")

-- SUPER + SHIFT + ALT + T: Monkeytype, T for type.
--
-- No unbind: the chord is free in stock Omarchy. T carries SUPER ("Toggle
-- window floating/tiling"), SUPER + CTRL ("Activity") and SUPER + CTRL + ALT
-- ("Show time"), but not these modifiers, and nothing reaches T (code 28)
-- through a keycode-spelled bind.
--
-- Class-matched like Calendar above. A bare "Monkeytype" would also focus a
-- browser tab with the site open, since its title says Monkeytype too.
o.bind("SUPER + SHIFT + ALT + T", "Monkeytype",
  "omarchy-launch-or-focus-webapp 'chrome-monkeytype\\.com__' 'https://monkeytype.com/'")

-- It opens on the focused screen's 6, beside YouTube: both are breaks, kept
-- off the workspaces you work on. Not silent, for the reason given in the
-- WhatsApp block: pressing the key should take you there.
slot_window("^chrome-monkeytype\\.com__.*$", 6)

-- SUPER + SHIFT + Y: YouTube, which opens on the focused screen's 6.
--
-- Video is the one thing that should never share a workspace with what you
-- are working on -- it is either what you are watching or it is in the way --
-- so it gets a workspace of its own, one past the chat corner on 5.
--
-- Omarchy's binding opens a new window on every press. bin/youtube-launch
-- keeps that on a workspace 6 only; from anywhere else it takes you back to
-- the YouTube already open on either screen's 6, and opens a new one only when
-- there is none. The
-- unbind is required for the usual reason -- see the Gmail block above.
hl.unbind("SUPER + SHIFT + Y")
o.bind("SUPER + SHIFT + Y", "YouTube", "youtube-launch")

-- Matched with Omarchy's own pattern for this window rather than the
-- `^chrome-...` shape used above, since default/hypr/apps/browser.lua already
-- catches it as `^.+-youtube\.com__.*$` -- browser-agnostic, so it still holds
-- if the default browser stops being Chromium. Not silent, for the reason
-- given in the WhatsApp block: pressing the key should take you to the video.
slot_window("^.+-youtube\\.com__.*$", 6)

-- SUPER + ALT + P: play or pause YouTube, from any workspace.
--
-- bin/youtube-toggle pauses whichever YouTube video is playing -- the web app
-- above or a browser tab -- and the next press plays that same one again, even
-- with several open. With its window closed it plays whatever YouTube is open
-- in any browser, and with none it says so in a toast. Focus stays where it
-- is: the point is to stop the video without going to it.
--
-- P for play. No unbind: the chord is free in stock Omarchy. P carries SUPER
-- ("Pseudo window"), SUPER + CTRL ("Power") and SUPER + SHIFT ("Google
-- Photos"), but not these modifiers, and nothing reaches P (code 33) through
-- a keycode-spelled bind.
o.bind("SUPER + ALT + P", "YouTube play/pause", "youtube-toggle")

-- SUPER + RETURN: a terminal in the directory you are looking at.
--
-- Stock Omarchy already opens the new terminal in the focused *terminal's*
-- cwd. bin/term-here adds the two windows where it gets that wrong: a file
-- manager, where "the directory I am looking at" means something and Omarchy
-- answers $HOME, and a terminal running tmux, where it answers the directory
-- tmux was started in rather than the pane's. Every other case is handed
-- straight back to omarchy-launch-terminal, so the key is unchanged
-- everywhere else. With a file selected it also pre-types the relative path.
--
-- The unbind is required, not tidiness, for the same reason as the Gmail block
-- above: Omarchy binds this key in default/hypr/bindings/applications.lua and
-- its o.bind() throws away the handle hl.bind() returns, so there is no object
-- to call :set_enabled(false) on. Binding over it would leave *both*
-- registered, and `hyprctl binds` would list two commands on SUPER+RETURN.
--
-- A bare command string rather than `{ launch = ... }`: the script does its own
-- `setsid uwsm-app --`, exactly as omarchy-launch-terminal does, so wrapping it
-- again here would nest one scope inside another.
--
-- Description kept as "Terminal" so `omarchy menu keybindings` reads the same
-- as it always did.
hl.unbind("SUPER + RETURN")
o.bind("SUPER + RETURN", "Terminal", "term-here")

-- SUPER + SHIFT + F: the file manager, in the directory you are looking at.
--
-- The mirror of SUPER+RETURN above. Omarchy ships most of it as
-- omarchy-launch-nautilus-cwd -- `nautilus --new-window
-- "$(omarchy-cmd-terminal-cwd)"` -- parked on SUPER+ALT+SHIFT+F ("File manager
-- (cwd)") while the plain key opens $HOME, so this block used to do nothing
-- but swap which of the two sat on the key that gets pressed. tmux is what it
-- cannot do: omarchy-cmd-terminal-cwd cannot see inside a pane, so bin/tmux-cwd
-- answers that case and bin/files-here runs Omarchy's exact command on
-- whichever of the two directories applies.
--
-- No fallback is needed for a window that is not a terminal:
-- omarchy-cmd-terminal-cwd answers $HOME for anything it cannot read a cwd
-- from, which is exactly what SUPER+SHIFT+F did before.
--
-- The unbind is required for the usual reason -- see the Gmail block above --
-- and the description stays "File manager" for the same reason SUPER+RETURN
-- stays "Terminal": it says what the key is for, not how it works out the
-- directory. A bare command string for the reason given above, too: the script
-- does its own `setsid uwsm-app --`.
--
-- Omarchy's own SUPER+ALT+SHIFT+F is left alone, and now differs from this key
-- only inside tmux -- which is the one place to reach for if this ever answers
-- a directory that looks wrong.
hl.unbind("SUPER + SHIFT + F")
o.bind("SUPER + SHIFT + F", "File manager", "files-here")

-- SUPER + ]: focus the next monitor.
--
-- The same dispatcher CTRL+ALT+TAB already carries -- Omarchy's own
-- "Focus on next monitor", from default/hypr/bindings/tiling.lua -- moved onto
-- a key that can be pressed with one hand. With two monitors "+1" is a toggle;
-- with three it cycles, so there is no separate reverse binding here.
--
-- No unbind, unlike most of the blocks above: stock Omarchy leaves plain
-- SUPER + BRACKETRIGHT free. Only SUPER + ALT + BRACKETRIGHT is taken ("Make
-- webcam overlay larger"), and that is a different chord.
--
-- This key rather than SUPER + MINUS, which was the first attempt: Omarchy
-- binds the -/= pair to horizontal window resize, and taking one half of it
-- leaves the other half orphaned. Nothing here should cost a stock binding
-- when a free key does the same job. Note that the resize row is spelled in
-- keycodes upstream (`SUPER + code:20`), so unbinding it would have had to
-- name it that way too -- "SUPER + MINUS" would not have matched, and both
-- commands would have stayed live on the one key.
o.bind("SUPER + BRACKETRIGHT", "Focus on next monitor", hl.dsp.focus({ monitor = "+1" }))

-- SUPER + \: back to the workspace you came from.
--
-- The same dispatcher SUPER + CTRL + TAB already carries -- Omarchy's own
-- "Former workspace", from default/hypr/bindings/tiling.lua -- moved onto a key
-- that can be pressed with one hand, for the same reason SUPER + ] exists
-- above. It is a toggle rather than a direction: `workspace previous` remembers
-- where you were, so pressing it twice puts you back, and there is nothing to
-- bind in reverse.
--
-- Not to be confused with the two neighbours already on TAB: SUPER + SHIFT +
-- TAB is "Previous workspace", meaning one step down in numeric order (`e-1`),
-- and SUPER + TAB is `e+1`. This key ignores the numbering entirely.
--
-- No unbind, as with SUPER + ] above: backslash is untouched in stock Omarchy.
-- It appears in neither `hyprctl binds` nor the keybindings menu, and the only
-- keycode-spelled chords in the tree are 20/21 (window resize), 34/35 (webcam
-- overlay) and 201 (the menu key) -- so unlike SUPER + MINUS, nothing reaches
-- this key under a name a plain-keysym unbind would miss.
--
-- Description kept identical to the stock binding's so `omarchy menu
-- keybindings` shows the two keys as the one command.
--
-- Note that `previous` is global rather than per-monitor: it remembers the last
-- workspace left on *any* monitor, so on a multi-head setup this can pull focus
-- to the other screen. `previous_per_monitor` is the variant to swap in if that
-- ever grates.
o.bind("SUPER + BACKSLASH", "Former workspace", hl.dsp.focus({ workspace = "previous" }))

-- SUPER + I: where would these keys open?
--
-- SUPER+RETURN and SUPER+SHIFT+F both work a directory out of the focused
-- window -- a tmux pane's cwd, a Nautilus folder, or whatever Omarchy's own
-- reader makes of it -- and none of that is visible until a window appears.
-- bin/peek-here asks both the same question they ask themselves and puts the
-- answer in a toast, the shape SUPER+ALT+CTRL+M already uses for a keypress
-- with no window of its own. Over imv it leads with the image's path instead,
-- and invoking the toast copies that.
--
-- Unbound first for the usual reason (see the Gmail block): Omarchy 4.5 put
-- "Switch input language" on SUPER + I, and "... back" on SUPER + SHIFT + I,
-- in default/hypr/bindings/input-method.lua. Both cycle Fcitx input methods,
-- and with one layout and no input method installed there is nothing to
-- cycle -- `omarchy-input-method status` says so. If that ever changes, one
-- side has to move to another key. Otherwise the only chord on I is SUPER +
-- CTRL + I ("Toggle locking on idle"), which is unrelated, so "i for info"
-- carries no ambiguity. SUPER + U is still the only wholly unbound letter if
-- this key is ever wanted for something else.
hl.unbind("SUPER + I")
o.bind("SUPER + I", "Peek at target directory", "peek-here")

-- SUPER + SHIFT + I: save the clipboard's image where SUPER + I points.
--
-- bin/paste-here reads the directory through the same term-here --print the
-- peek does, then asks for a name in Omarchy's own input popup with a
-- timestamped one showing: type to replace it, Enter to keep it, Escape to
-- save nothing. Once saved, the file's full path replaces the image on the
-- clipboard. Shift on the peek's key because it acts on the peek's answer.
--
-- Unbound for the same reason as SUPER + I above.
hl.unbind("SUPER + SHIFT + I")
o.bind("SUPER + SHIFT + I", "Save clipboard image to target directory", "paste-here")

-- SUPER + J: Omarchy's "Toggle window split", but only where there is a split.
--
-- Stock Omarchy binds this to hl.dsp.layout("togglesplit") in
-- default/hypr/bindings/tiling.lua. togglesplit is a dwindle layout message,
-- and SUPER+L ("Toggle workspace layout") can put any one workspace on
-- scrolling -- workspace 1 lives there. Hyprland then refuses the message and
-- puts "Runtime error in lua: ?:?: no such layoutmsg for scrolling" on screen
-- on every press. Scrolling has no split to toggle, so there the key does
-- nothing.
--
-- The layout is read off the focused window's workspace, since that window is
-- the one togglesplit acts on. No window, no split to toggle either.
--
-- The unbind is required for the usual reason -- see the Gmail block above.
-- Description kept identical to the stock binding's, as with SUPER + \ above.
hl.unbind("SUPER + J")
o.bind("SUPER + J", "Toggle window split", function()
  local window = hl.get_active_window()
  if window and window.workspace and window.workspace.tiled_layout == "dwindle" then
    hl.dispatch(hl.dsp.layout("togglesplit"))
  end
end)

-- SUPER + ALT + D: is this English word spelled right, and what does it
-- mean? SUPER + ALT + SHIFT + D: the same for an Estonian word.
--
-- Press the key, type the word into Omarchy's text popup (or paste it), and
-- Enter. bin/word-peek asks, opens a window, and bin/word does
-- the lookup: the spelling first (mallicious -> malicious, korvits ->
-- kõrvits), then the word explained in both languages whichever one it is in
-- -- its counterpart in the other language and what each means -- from
-- Google's dictionary data, Wiktionary, Sõnaveeb and the EKI archive. A gap
-- the web leaves goes to Claude, under a heading that says it is Claude's.
-- The page is shown rendered, in the pager, as SUPER + ALT + L's table is.
--
-- Two keys rather than guessing the language: tee, need and kole are words
-- in both and mean different things in each, so only the person asking
-- knows which one they mean.
--
-- The window goes to the scratchpad, not the current workspace. A lookup is
-- a second when the web has the word and closer to ten when Claude is asked,
-- so SUPER + S puts it away to wait; word-peek raises a notification when the
-- page is ready and the window is not in front, and its button brings the
-- window back. "silent", yet the keypress still shows the scratchpad:
-- word-peek brings it up itself, then focuses its window. Left to the rule,
-- the scratchpad did not reliably come up, and a rule that sometimes shows it
-- races a script that shows it -- see show_self in bin/word-peek.
--
-- D for dictionary, on the same SUPER + ALT row as L and M, the other keys
-- that answer something without leaving what you are doing. No unbind: D
-- carries SUPER + SHIFT ("Docker"), SUPER + CTRL ("Display"), SUPER + CTRL +
-- ALT ("Calendar") and SHIFT + ALT ("Download Video from Web App") in stock
-- Omarchy, but neither of these, and nothing reaches D (code 40) through a
-- keycode-spelled bind.
--
-- Sized like msg-peek's window and opaque for the same reason: it is for
-- reading. 760 tall fits the laptop panel's 960 logical pixels with the bar.
o.window("^(word-peek)$", {
  workspace = "special:scratchpad silent",
  float = true,
  center = true,
  size = { 960, 760 },
  tag = "-default-opacity",
  opacity = "1.0 1.0",
})

-- Tagged a terminal, which it is, so SUPER + C copies the selection there.
-- Omarchy's universal copy sends Ctrl+Shift+C to windows tagged "terminal"
-- and Ctrl+C to the rest, and its terminal tag goes by window class
-- (default/hypr/apps/terminals.lua) -- which word-peek's private app-id does
-- not match. Untagged, the window got Ctrl+C, which less takes as interrupt
-- and, with --quit-on-intr, closed the page instead of copying from it.
--
-- A rule of its own because a rule carries one tag, and the one above is
-- busy taking default-opacity off. The tag also opts the window into
-- Omarchy's terminal transparency, but that rule comes from Omarchy's
-- defaults, which load before this file, so the opacity above still wins.
o.window("^(word-peek)$", { tag = "+terminal" })

-- The lookup's picture: the Wikipedia image word-peek opens in imv beside
-- the page, under an app-id of its own (imv -i). On the scratchpad with the
-- page, so SUPER + S hides and shows the two together, and silent and
-- without focus, so the page keeps the keys. word-peek sizes and places
-- both windows once the picture is up, which is why no size or position is
-- given here; opaque, like the page, because it is for looking at.
o.window("^(word-peek-picture)$", {
  workspace = "special:scratchpad silent",
  float = true,
  no_initial_focus = true,
  tag = "-default-opacity",
  opacity = "1.0 1.0",
})

-- A bare command, like paste-here's: word-peek puts up the popup first and
-- opens the terminal itself, with its own `setsid uwsm-app --`, only once
-- there is a word -- so Escape in the popup leaves no window behind.
o.bind("SUPER + ALT + D", "Look up English word", "word-peek --en")
o.bind("SUPER + ALT + SHIFT + D", "Look up Estonian word", "word-peek --et")
