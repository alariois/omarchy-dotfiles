# Plan: `bwu set` and `bwu add`

Status: draft. Nothing here is built yet. Decided so far: the five answers
in "Decisions" below; the parts still marked *(proposal)* wait on the open
questions at the end.

## Decisions

- **`-u`** takes its value from the command line -- `-u alari@x.ee` -- and,
  given none, asks, with the current username filled in.
- **`-g`** makes 24 characters with symbols (`bw generate -ulns --length
  24`); `-g N` another length.
- **`set` changes more than -u, -p and -f**: it also removes files
  (`--rm-file`), changes the name and URL (`--name`, `--url`), moves the
  item (`--folder`), and edits its notes (`--notes`).
- **`add` makes logins, secure notes and cards.** Identity and SSH key can
  come later.
- **Accounts** (bwu knows several since `bwu login`; `lib/bw.sh`): `set`
  follows the item -- the list is every account's, as in `bwu get`, `-a NAME`
  narrows it, and every bw call runs as the account the item is in. `add`
  makes a new item, which has no account to follow, so it needs `-a NAME`,
  and refuses without one rather than guess where a secret goes. `bwu add
  [text] -f file...`, which attaches files to an item that is there, stays as
  it is: it follows that item's account, and takes no `-a`.

`bwu set` changes an item that exists: its username, its password, or an
attached file. `bwu add` makes a new item -- type, name, folder (an existing
one, or a new one), and what that type holds.

---

## What bw gives us, and where it falls short

Checked in the installed bw CLI (2026.2.0), not assumed:

- **`bw edit item <id>` and `bw create item` read the item from stdin**, as
  base64 JSON, when it is not given as an argument. So a password never has
  to go on a command line, where `ps` would show it to every user.
- **`bw edit` loses the old password.** Bitwarden's apps put the old password
  in the item's password history when it changes; the CLI's edit calls
  `updateWithServer` without the original item, so that step never runs. It
  does take `passwordHistory` from the JSON it is given -- so `bwu set -p`
  must put the old password there itself, or it is gone for good.
- **`bw edit` works on bw's local copy.** Changed since on the phone or in the
  browser, and the edit either overwrites that change or is turned away as
  out of date. So every write starts with `bw sync`, and edits the item as the
  server has it now -- not as the cache remembers it.
- **Files cannot be replaced, only added and deleted**:
  `bw create attachment --file <path> --itemid <id>`, and
  `bw delete attachment <id> --itemid <id>`. A "replace" is: upload the new
  file, then delete the old one -- in that order, so a failure never leaves
  the item without either.
- **Folders**: `bw create folder`, the JSON `{"name": "..."}` on stdin.
- **Passwords**: `bw generate`, by default 14 characters of upper and lower
  case and digits; `-s` adds symbols, `--length`, and `-p --words N` for a
  passphrase.
- **Templates**: `bw get template item`, `item.login`, `item.secureNote`,
  `item.card`, `folder` -- the starting JSON for `bwu add`.

---

## `bwu set`

```
bwu set [options] [search]

  -a, --account NAME      only that account's items in the list; without it,
                          every account's, and the item's own account is used
  -u, --username [VALUE]  the new username; with no value, asked, the current
                          one filled in
  -p, --password          the new password, typed twice, hidden
  -g, --generate [N]      a new password: N characters (24) with symbols
  -f, --file PATH         an attached file, from PATH: replaces the item's file
                          of the same name, or is added -- repeatable
      --rm-file NAME      deletes the attached file NAME -- repeatable
      --name NAME         a new name for the item
      --url URL           the item's website; repeated, its websites, in order.
                          Replaces the ones it has
      --folder NAME       moves it; a folder that does not exist is made, after
                          asking. "" for no folder
      --notes             the item's notes, in $EDITOR
  -y, --yes               no confirmation
  -n, --dry-run           show what would change, change nothing
      --update            sync and cache the vault anew first, as for get
```

At least one change. Search works as in `bwu get`: none opens fzf on
everything; `bwu set -p 'alari superspot.ee'` opens it searched, and takes
the one item at once if the search names one.

**Optional values and the search.** `-u` and `-g` take a value only when one
follows that is not an option -- for `-g`, a number. So `bwu set -u github`
reads `github` as the new username, not as a search: search text goes before
such an option (`bwu set github -u`), or the option is followed by another
(`bwu set -u -p github`).

### What -u and -p mean, by type -- the same as in `bwu get`

| type          | `-u`             | `-p` / `-g`                         | `--url` | the rest |
|---------------|------------------|-------------------------------------|---------|----------|
| login         | username         | password                            | yes     | yes      |
| card          | cardholder name  | card number (`-g`: refused)         | --      | yes      |
| secure note   | --               | the note's text, in `$EDITOR`       | --      | yes      |
| identity, SSH | --               | --                                  | --      | yes      |

"The rest" is `-f`, `--rm-file`, `--name`, `--folder` and `--notes`; on a
secure note `--notes` is the same as `-p`. The list shows only the items
everything asked for applies to: `-u` lists logins and cards, `--url` only
logins, `-f` everything.

### The run, step by step

1. **Options checked first**, before any prompt: files exist and are
   readable, -u has a value, the combination makes sense.
2. **Unlock**, if this terminal is not -- as `bwu get` does.
3. **Pick the item**, from the cache: instant, as in `bwu get`. From here
   on every bw call is `bw_as` the item's account (`lib/bw.sh`).
4. **Collect the new values**: the password typed twice and compared, or
   generated; the note opened in `$EDITOR` (see "Secrets" below).
5. **`bw sync`, then the item as the server has it** (`bw get item <id>`),
   both as the item's account. If
   it differs from the cache -- changed elsewhere since -- the summary says so.
6. **The summary**, then a question, default no:

   ```
   item      Superspot · superspot.ee · folder Work
   name      Superspot  ->  Superspot prod
   username  alari@old.ee  ->  alari@superspot.ee
   password  replaced; the old one kept in the item's password history
   url       superspot.ee  ->  app.superspot.ee
   folder    Work  ->  Clients (new)
   notes     changed (3 lines -> 5)
   file      id_ed25519 (411 B)  ->  replaced by ./keys/id_ed25519 (412 B)
   file      contract.pdf        ->  added (2.1 MB)
   file      old-cert.pem        ->  deleted

   Change this item? [y/N]
   ```

7. **The changes, in the order that loses nothing:**
   1. a new folder made, if one is;
   2. new files uploaded;
   3. the item edited -- name, username, password (the old one first put at
      the head of the password history, the history cut to Bitwarden's five),
      URLs, folder, notes;
   4. the replaced files, and those `--rm-file` names, deleted.

   A failure in 1 or 2 changes nothing else. A failure in 3 leaves the new
   files beside the old ones, and says so. A failure in 4 leaves a file that
   was to go, and says which.
8. **The cache rebuilt** from bw's local copy -- already in step with the
   server after step 5 and the writes -- so the next `bwu get` shows the
   change.
9. **The new state shown**, as `bwu get` would show it, the new password
   included unless `-c` copies it instead *(proposal)*.

---

## `bwu add`

```
bwu add -a NAME [options] [name]

  -a, --account NAME     the account the item is made in -- required; with
                         -f alone and no -a, add attaches files to an item
                         that is there, as it does now
  -t, --type TYPE        login (the default), note, card       (proposal)
      --folder NAME      a folder; one that does not exist is made, after asking
  -u, --username VALUE
  -p, --password         typed twice, hidden
  -g, --generate [N]
      --url URL          repeatable
  -f, --file PATH        attached after the item is made -- repeatable
  -y, --yes   -n, --dry-run
```

Anything not given is asked for, in this order -- so `bwu add` alone walks
through all of it, and `bwu add -t login --folder Work -u me@x.ee -g --url
x.ee "X"` asks only "Go ahead?":

1. **Type**: login, secure note, card *(proposal: identity and SSH key later)*.
2. **Name**: for a login with a URL, the URL's host as the default.
3. **Folder**: fzf over "(no folder)", every folder of the `-a` account, and
   "+ new folder...", which asks for a name and makes it with `bw create
   folder`, as that account.
4. **The type's fields**:
   - login: username, password (typed or generated), URL -- more than one
     with `--url` again;
   - note: the text, in `$EDITOR`;
   - card: holder, number, expiry month and year, code -- number and code
     typed hidden.
5. **Files** to attach, if any were given.
6. **Already there?** An item of the same name, or a login with the same
   host and username, is shown, with three choices: add anyway, change that
   one instead (`bwu set`), or stop.
7. **Summary, then a question**, as for `set`.
8. **Made**: `bw create item` from the template, filled in, on stdin; then the
   files; then the cache rebuilt; then the new item shown, as `bwu get` would.

---

## Secrets: where they go, and where they never go

- **Never on a command line**: no password, note or card number as an
  argument to bw, jq or anything else. They reach jq through the environment
  of that one process (readable only by you), or through stdin; the finished
  item goes to `bw encode | bw edit` / `bw create` through a pipe.
- **Typed, never echoed**: password prompts are hidden and asked twice.
- **Notes in `$EDITOR`**: the text goes into a file in `$XDG_RUNTIME_DIR` --
  in memory, `0700`, yours alone -- which is deleted when the editor closes,
  whatever happens.
- **Not on screen unless asked**: the summary says a password "is replaced",
  never what it is or was.

---

## Tests

A fake bw like the one `bwu move` was tested against -- accounts, a
"server" per account, `sync`, `get item`, `create item`, `create folder`,
`create attachment`, `delete` -- grows `edit item` and `generate`, and
records each write. Then:

- `set -u`, `-p` (typed through a pty), `-g`: the change made, the old
  password at the head of the history, the history cut at five;
- `set -f`: a same-named file replaced in the right order, a new one added;
  each failure point leaves what the plan says, and nothing lost;
- `set --rm-file`, `--name`, `--url` (one, and several), `--folder` (an
  existing one, a new one, and none), `--notes` (through a fake `$EDITOR`);
- `set -u` with no value asks, the current username filled in; `-u github`
  is a username, `github -u` a search;
- an item changed on the "server" after it was cached: the edit goes against
  the server's version, and the summary says so;
- `add` of each type, a new folder, the "already there" question;
- `--dry-run` writes nothing; no to the question writes nothing;
- a secret never in any process's command line: every fake bw, jq and the
  rest log their argv, and the test greps it for the test passwords.

---

## Open questions

Each has a proposal, which is what gets built unless you say otherwise.

1. **After a password is set: shown, copied, or neither?** *Proposal:* shown
   as `bwu get` shows it; `-c` copies it instead.
2. **Always ask before changing?** *Proposal:* yes, default no; `-y` skips it.
3. **Personal vault only?** *Proposal:* yes. Items in an organisation need its
   collections chosen too; `set` refuses them, saying so, and `add` makes
   items in the personal vault.
4. **TOTP and custom fields?** *Proposal:* later -- `--totp` to set an item's
   authenticator key would be the first.
5. **`--url` with several websites**: *proposal:* replaces the list, as above.
   The other way would be `--add-url` and `--rm-url` -- more to type, less to
   lose.
