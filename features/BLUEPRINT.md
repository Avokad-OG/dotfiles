# Feature blocks

A user's setup is assembled from blocks. One block is one tool or one feature, it lives in one file, and
it owns everything about that tool: the packages, the config links, the shell rc content and any step that
is not a package install. `manifest.sh` says which blocks each profile uses, in execution order.

This file is the guide for adding one. It is deliberately not a `.sh` file, so nothing sources it.

## The shape of a block

A block is a file named after the block: `features/<name>.sh`, lowercase and hyphenated. That file name is
the block's only identifier — it is what `manifest.sh` lists, and it determines the array names.

A block declares up to six arrays, **all of them optional**:

| Array | Holds | Example |
|---|---|---|
| `feature_<name>_apt` | Debian/Ubuntu package names | `ripgrep` |
| `feature_<name>_mason` | Mason tools, `tool` or `tool=bin` | `tree-sitter-cli=tree-sitter` |
| `feature_<name>_parsers` | tree-sitter parsers | `lua` |
| `feature_<name>_links` | `repo-relative-path\|absolute-destination` | `.config/x\|$HOME/.config/x` |
| `feature_<name>_requires` | blocks that must run before this one | `neovim` |
| `feature_<name>_steps` | functions defined in this file, run in order | `install_x` |

Declare only what you use. A block that installs one package is five lines.

**Always use `tool=bin` when the binary is not named after the tool.** The
bootstrap waits for the *binary*, so a wrong name makes it wait for a file that
will never appear: the install then sits out the full timeout with every tool
correctly installed, and reports them missing. Five tools in this repo differ —
`tree-sitter-cli` → `tree-sitter`, `css-lsp` → `vscode-css-language-server`,
`html-lsp` → `vscode-html-language-server`, `json-lsp` →
`vscode-json-language-server`, `xmlformatter` →
`xmlformat`. Check by listing `~/.local/share/nvim/mason/bin` on a machine that
has them; a stub cannot tell you, because a stub creates the names you ask it to
create.
 A hyphenated block name uses
underscores in the array name: `features/fd-find.sh` declares `feature_fd_find_apt`.

Every file starts with:

```bash
# shellcheck shell=bash disable=SC2034
# One sentence: what this block is for.
```

`SC2034` is disabled because the arrays are read by `lib.sh`, not by the file itself.

## The smallest possible block

`features/tree.sh`, complete:

```bash
# shellcheck shell=bash disable=SC2034
# tree, for when eza is not the right tool.
feature_tree_apt=(
  tree
)
```

## Adding shell rc content

rc content is not a data array — it is a step, because it is a write with a URL or a file behind it. Use
`append_rc_text`, which names a marked region, updates it in place when the content changes, and refuses
content that fails `bash -n`:

```bash
fd_rc() {
  append_rc_text fd-find "$HOME/.bashrc" <<'EOF'
if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
  alias fd='fdfind'
fi
EOF
}

feature_fd_find_steps=(
  fd_rc
)
```

Three rules that matter:

- **Guard anything that refers to a binary** with `command -v`. An unguarded `alias ls='eza …'` turns a
  removed package into a broken command in every shell, which is worse than a stale line.
- **Quote the heredoc delimiter** (`<<'EOF'`) so `$HOME` and backticks survive into the rc file instead of
  being expanded while the installer runs.
- **One region per block.** The marker is `# >>> dotfiles: <block-name> >>>`, so a block can only ever own
  its own region. Two blocks cannot collide, and the region can be removed as a unit later.

## Steps that are not rc content

A step is a function in the block file, named in `_steps`, run in manifest order. The contract:

- **Idempotent.** Check the desired state first and report `skip` through `log_skip` when already done.
- **Log through the shared functions**: `log_info`, `log_ok`, `log_skip`, `log_warn`, `log_error`. Never a
  bare `echo`.
- **Run commands through `run_quietly`** (`run_quietly curl -fL …`) so a failure is reported once, with the
  command line, instead of scrolling past.
- **Return non-zero on failure** and leave a message naming the remedy.
- **No arguments.** The runner calls `"$step"` with none. Read what you need from `$HOME`, `$DOTFILES_DIR`
  or the pins in `lib.sh`. The one exception is an rc step, which takes an optional destination and
  defaults to `~/.bashrc` — that is how the macOS installer reuses the same content for `~/.zshrc`:
  `local rc_file="${1:-$HOME/.bashrc}"`.
- **No site values, no absolute home paths.** `$HOME`, `$DOTFILES_DIR` and `${VAR:-default}` only.

`$DOTFILES_DIR` is the checkout the installer is running from — use it for tracked assets (theme files,
`themes-install/…`), never a hardcoded `~/dotfiles`.

## The one hook: `editor_bootstrap`

A block may define `editor_bootstrap`, and the runner calls it **once, after every
block's steps** — never as a step, because it needs every other block's packages
in place first. `features/neovim.sh` provides it: one headless session that syncs
plugins, installs the profile's Mason tools and parsers, then verifies them.

If you write one, follow the same shape: fail the run when the thing you promised
is missing, warn when the thing may legitimately be absent, and take the lists
from `PROFILE_MASON` / `PROFILE_PARSERS` rather than declaring your own.

Put the per-user runtime directories on `PATH` yourself. A block's `*_path()` step
writes them into `~/.bashrc`, which serves *future* shells — the hook runs in this
one, and without them a tool that shells out to a runtime it just installed fails
as if the runtime were missing.

The wait it drives is two limits, not one: a cap on the whole step
(`BOOTSTRAP_TIMEOUT_MS`, 10 min) and a much shorter window with *no progress at
all* (`BOOTSTRAP_STALL_MS`, 3 min). Progress means a new plugin, parser or
binary, or a growing Mason log — so a slow npm build is not a stall, while an
item that will never arrive is reported in three minutes instead of ten. On
failure the session names every missing item, keeps its full output, and exits
non-zero. It also prints its own verdict line: `nvim` exits 0 even when the
script it ran raised, so the shell treats a session without that verdict as a
failure.

## Registering the block

1. Write `features/<name>.sh`.
2. Add its name to `PROFILE_REGULAR` and/or `PROFILE_VM` in `manifest.sh`, **in dependency order** —
   array order is execution order.
3. Run `./install-vm-ubuntu.sh --check` (or `./install-ubuntu.sh --check`). It validates the manifest and
   prints the resolved footprint without touching anything.

Removing a block is the reverse: delete its line from the manifest, delete the file. If it had rc content,
the region already written to a user's `~/.bashrc` stays there — removing it is the uninstaller's job, and
the markers are what make that possible.

## What `--check` rejects

Every one of these aborts before anything is installed:

- a block listed in a profile with no `features/<name>.sh`
- an array whose name no block accounts for (a typo, or a leftover from a renamed block)
- a `_steps` entry that is not a defined function
- a `_links` entry without its `|`, or whose repo half does not exist
- a `_requires` entry that names a block which is not enabled before it
- a Mason entry declared as `tool=` with no binary
- the same Mason tool declared with two different binaries
- a block that declares nothing at all

It warns, without aborting, when the same apt package is claimed by two blocks (deduplicated, with both
names printed) and when the font block is missing from a profile.

## Before you call it done

- `bash -n features/<name>.sh`
- `shellcheck -x features/<name>.sh`
- `<installer> --check` shows the block with the counts you expect
- the block's steps are idempotent: run the installer twice, the second run reports `already …` and `skip`
