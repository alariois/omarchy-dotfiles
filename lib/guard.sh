# What aws-guard, az-guard and cloud-load share: the copies in Bitwarden of the
# guarded keys and of env.yaml, which are what a new machine gets them from. Source lib/env.sh, lib/cloud.sh
# and lib/bw.sh first.
#
# One login item per key, in the personal vault of one bwu account: the key's
# id as its username, the secret as its password. The caller sets item_name;
# bw_open sets bw_account when it is empty.

# One approval covers a run, from unlocking Bitwarden to storing the keys, and
# ends with it: left in the terminal it would be root for whatever runs there
# next, and so every key in root's store. A script that sets an EXIT trap of
# its own calls this in it.
guard_forget_sudo() { sudo -k 2>/dev/null || true; }
trap guard_forget_sudo EXIT

guard_explain() { sed 's/^/    /' <<<"$1" | grep -v '^    $' | head -n 6; }

# The copy of env.yaml in Bitwarden: decrypted, as the note of one item. That is
# the list of accounts, and the keys of those not guarded. Every machine
# encrypts its own env.yaml to an age key of its own, so no key travels.
ENV_ITEM="env.yaml (omarchy-dotfiles)"
# A note may be 10000 characters encrypted, which is a quarter less in plain.
ENV_ITEM_MAX=7000
bundle="" bundle_account=""

# bwu's own way in: a fingerprint, and a master password only when an account
# is not unlocked yet. Every account, synced; one out of reach is left out.
bw_unlock() {
  local n
  local -A pid=()
  BW_KEYS=$(BW_SESSION_KEEP_SUDO=1 "$DOTFILES/bin/bw-session") || die "Bitwarden stays locked -- nothing was changed"
  bw_read_keys
  unset BW_KEYS
  for n in "${!BW_KEY[@]}"; do
    bw_as "$n" sync >/dev/null 2>&1 &
    pid[$n]=$!
  done
  for n in "${!pid[@]}"; do
    wait "${pid[$n]}" || { cloud_bad "could not reach Bitwarden for $n -- going on without it"; unset "BW_KEY[$n]"; }
  done
  (( ${#BW_KEY[@]} )) || die "no Bitwarden account could be reached -- nothing was changed"
  bundle_find
}

# Every item this repo keeps, in every account, as one JSON list, each with the
# bwu account it is in. Filtered here, not by bw: its search is not exact.
# Only your own: an organisation's items are listed with them, and a colleague
# can give one there any name, this repo's included.
bw_ours() {
  local n
  while IFS= read -r n; do
    bw_as "$n" list items 2>/dev/null |
      jq -c --arg a "$n" '.[] | select(.organizationId == null and (.name | endswith("(omarchy-dotfiles)"))) | . + {account: $a}' || return 1
  done < <(bw_unlocked) | jq -sc .
}

# The copy of env.yaml, into bundle and bundle_account; empty when there is none.
bundle_find() {
  local found
  found=$(bw_ours) || die "could not read the Bitwarden items -- nothing was changed"
  found=$(jq -c --arg n "$ENV_ITEM" 'map(select(.name == $n))' <<<"$found")
  (( $(jq length <<<"$found") < 2 )) ||
    die "Bitwarden has more than one item \"$ENV_ITEM\" ($(jq -r 'map(.account) | join(", ")' <<<"$found")) -- delete all but the right one"
  bundle=$(jq -c '.[0] // empty' <<<"$found")
  bundle_account=""
  [[ -z $bundle ]] || bundle_account=$(jq -r .account <<<"$bundle")
}
bundle_text() { jq -r '.notes // ""' <<<"$bundle"; }
bundle_json() { bundle_text | yq -o json '.'; }

# This machine's env.yaml into Bitwarden, over the copy there.
bundle_save() {
  local account=$1 text id
  text=$(sops_plain) || { cloud_bad "could not open env.yaml"; return 1; }
  if (( ${#text} > ENV_ITEM_MAX )); then
    cloud_bad "env.yaml is ${#text} characters, more than a Bitwarden note holds -- not saved"
    return 1
  fi
  if [[ -n $bundle ]]; then
    id=$(jq -r .id <<<"$bundle")
    jq -c --rawfile t <(printf '%s\n' "$text") 'del(.account) | .notes = $t' <<<"$bundle" |
      base64 -w0 | bw_as "$account" edit item "$id" >/dev/null 2>&1 || { cloud_bad "Bitwarden did not take env.yaml"; return 1; }
  else
    jq -nc --arg n "$ENV_ITEM" --rawfile t <(printf '%s\n' "$text") \
      '{type: 2, name: $n, notes: $t, secureNote: {type: 0}}' |
      base64 -w0 | bw_as "$account" create item >/dev/null 2>&1 || { cloud_bad "Bitwarden did not take env.yaml"; return 1; }
  fi
  bundle_known "$(env_json | env_hash)"
  cloud_ok "saved env.yaml in Bitwarden, $account: \"$ENV_ITEM\""
}
sops_plain() { env_key_env; sops --decrypt "$ENV_FILE"; }
bundle_known() { ( umask 077; mkdir -p "$CLOUD_STATE"; printf '%s\n' "$1" > "$CLOUD_SAVED" ); }

# After a guard changed env.yaml. Not over a copy another machine has changed
# since: that is for cloud-load to sort out. Never a reason to fail.
bundle_autosave() {
  if [[ -n $bundle && $(bundle_json | env_hash) != "$(cat "$CLOUD_SAVED" 2>/dev/null)" ]]; then
    cloud_bad "env.yaml in Bitwarden is not the one this machine last had, so it was left alone -- cloud-load compares them"
    return 0
  fi
  bundle_save "${bundle_account:-$bw_account}" || cloud_info "cloud-load --save tries again"
}

# Unlock, and settle on the account for a key: the one asked for, else the one
# env.yaml's copy is in.
bw_open() {
  local -a names
  bw_unlock
  [[ -n $bw_account ]] || bw_account=$bundle_account
  if [[ -z $bw_account ]]; then
    mapfile -t names < <(bw_unlocked)
    if (( ${#names[@]} == 1 )); then bw_account=${names[0]}
    else bw_account=$(ask_choice "Bitwarden account to keep this in (your own vault there)" "${names[0]}" "${names[@]}"); fi
  fi
  [[ -n ${BW_KEY[$bw_account]-} ]] || die "the Bitwarden account '$bw_account' is not unlocked"
}

# The items of that name, as a JSON list. Your own ones, as in bw_ours.
bw_items() {
  bw_as "$bw_account" list items 2>/dev/null |
    jq -c --arg n "$item_name" 'map(select(.organizationId == null and .name == $n))'
}

# The one item there must be, for --load.
bw_item() {
  local items
  items=$(bw_items) || die "could not read $bw_account's items"
  (( $(jq length <<<"$items") == 1 )) ||
    die "expected one item \"$item_name\" in $bw_account, found $(jq length <<<"$items")"
  jq -c '.[0]' <<<"$items"
}

# {username, password} on stdin, never on a command line, where ps would show
# it. Prints the new item's id; nothing when Bitwarden did not take it.
bw_save() {
  jq -c --arg n "$item_name" --arg t "$1" '{type: 1, name: $n, notes: $t, login: (. + {uris: []})}' |
    base64 -w0 | bw_as "$bw_account" create item 2>/dev/null | jq -r '.id // empty' || true
}
