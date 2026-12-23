# Neovim keymaps

<!-- Source for the keymap cheatsheet website. Keep website-ready Markdown. -->

## Core keymaps

### General

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<Esc>` | n | Clear search highlights | Only clears when highlights are active |
| `<Space>` | n/x/o | Leader | Map leader |
| `jk` | i | Exit insert mode (`<Esc>`) | |

### Clipboard

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>y` | n/x | Yank to system clipboard | Headless/SSH: OSC 52; plain `y` uses Neovim registers |
| `<leader>Y` | n/x | Yank line to system clipboard | Headless/SSH: OSC 52 |
| `<leader>p` | n/x | Paste from system clipboard | Headless/SSH: OSC 52 read (terminal may prompt) |
| `<leader>P` | n/x | Paste before from system clipboard | Headless/SSH: OSC 52 read (terminal may prompt) |

### Windows

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<C-h>` | n | Go to left window | Normal mode only |
| `<C-j>` | n | Go to lower window | Normal mode only |
| `<C-k>` | n | Go to upper window | Normal mode only |
| `<C-l>` | n | Go to right window | Normal mode only; replaces 0.13 `CTRL-L-default` clear-search/redraw |

### Diagnostics

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>cd` | n | Open diagnostic details | Floating window; `vim.diagnostic.open_float()` |

### Search and replace

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>rc` | n/x | Search and replace (confirm) | Literal search; visual prefills selection |
| `<leader>rr` | n/x | Search and replace (no confirm) | Literal search; visual prefills selection |

### Markdown callouts

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>mc` | n/x | Insert/wrap Markdown callout | Markdown buffers only; `:MarkdownCallout` command available |

## Plugin keymaps

> [!NOTE]
> These are plugin defaults unless noted otherwise. The only intentional remap
> is mini.surround's `gs*` prefix, because flash.nvim uses the `s` prefix.

### Snacks.nvim

Global keymaps:

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `;b` | n | Buffer picker | Opens focused on the list in normal mode; `dd` closes buffer |
| `;f` | n | File picker | Opens focused in the input in insert mode |
| `;g` | n | Grep picker | Live search in file contents |
| `;k` | n | Keymap picker | Search mappings; `<CR>` runs the selected mapping |
| `;n` | n | Notification picker | Snacks notifier history (all vim.notify messages) |
| `<leader>e` | n | File explorer | Hidden files shown |
| `<leader>gG` | n | Lazygit (cwd) | Opens in the current working directory |
| `<leader>gg` | n | Lazygit (root dir) | Opens at the git root; falls back to cwd outside a repo |
| `<leader>uC` | n | Colorscheme picker | Live preview; selection persists across sessions |

Picker defaults (contextual; input/list unless noted):

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<CR>` | n/i | Confirm selection | |
| `<S-CR>` | n/i | Pick window and jump | |
| `<Esc>` / `q` | n/i | Cancel / close | |
| `/` | n/i | Toggle focus input/list | |
| `i` | n | Focus input | List and preview windows |
| `j` / `k`, `<Down>` / `<Up>`, `<c-j>` / `<c-k>`, `<c-n>` / `<c-p>` | n/i | Move selection | |
| `<Tab>` / `<S-Tab>` | n/i | Select and move next/previous | |
| `<c-d>` / `<c-u>` | n/i | Scroll list down / up | |
| `<c-b>` / `<c-f>` | n/i | Scroll preview up / down | |
| `<c-s>` / `<c-v>` / `<c-t>` | n/i | Open in split / vsplit / tab | |
| `<c-q>` | n/i | Send selection to quickfix list | |
| `<c-g>` | i | Toggle live filtering | List window: print path |
| `<c-a>` | n/i | Select all | |
| `<a-d>` | n/i | Inspect item | |
| `<a-f>` / `<a-h>` / `<a-i>` / `<a-r>` | n/i | Toggle follow / hidden / ignored / regex | |
| `<a-m>` / `<a-p>` / `<a-w>` | n/i | Toggle maximize / preview / cycle window | |
| `<c-w>H` / `<c-w>J` / `<c-w>K` / `<c-w>L` | n/i | Move layout left / bottom / top / right | |
| `gg` / `G` | n | Jump to top / bottom | |
| `zt` / `zz` / `zb` | n | Scroll list top / center / bottom | |
| `?` | n/i | Toggle help | |
| `<C-Up>` / `<C-Down>` | i/n | Input history back / forward | Input window |
| `<C-c>` | i | Cancel | Input window |
| `<C-w>` | i | Delete word in input | Input window |
| `<C-r>#`, `<C-r>%`, `<C-r><C-a>`, `<C-r><C-f>`, `<C-r><C-l>`, `<C-r><C-p>`, `<C-r><C-w>` | i | Insert alt / filename / CWORD / file / line / full filename / cword | Input window |

Explorer defaults (file tree list):

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<CR>` / `l` | n | Open file or toggle directory | |
| `h` | n | Close directory | |
| `<BS>` | n | Go up one directory | |
| `.` | n | Focus current directory | Sets cwd |
| `H` | n | Toggle hidden files | Defaults to shown |
| `I` | n | Toggle ignored files | |
| `Z` | n | Close all directories | |
| `<leader>/` | n | Grep in current directory | |
| `<c-t>` | n | Open terminal in current directory | |
| `<c-c>` | n | Change tab directory to current directory | |
| `P` | n | Toggle preview | |
| `y` / `p` | n/x | Yank / paste file paths | `y` in n/x |
| `a` | n | Add file or directory | End with `/` for directory |
| `d` | n | Delete current/selected files | Uses system trash |
| `r` | n | Rename current file | |
| `c` / `m` | n | Copy / move current or selected files | Single file prompts for new name |
| `o` | n | Open with system application | |
| `u` | n | Refresh/update file tree | |
| `]g` / `[g` | n | Next / previous git change | |
| `]d` / `[d` | n | Next / previous diagnostic | |
| `]e` / `[e` | n | Next / previous error | |
| `]w` / `[w` | n | Next / previous warning | |

Buffers picker defaults:

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<c-x>` | n/i | Delete buffer | Input window |
| `dd` | n | Delete buffer | List window; used by `;b` |

Keymaps picker defaults:

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<a-g>` | n/i | Toggle global keymaps | |
| `<a-b>` | n/i | Toggle buffer-local keymaps | |

Dashboard defaults (start screen, buffer-local; opens when Neovim starts with no file arguments):

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<CR>` | n | Run focused dashboard action | |
| `c` | n | Config | Opens picker in the Neovim config directory |
| `f` | n | Find File | Uses Snacks picker |
| `g` | n | Find Text | Uses Snacks picker live grep |
| `n` | n | New File | `:ene \| startinsert` |
| `q` | n | Quit Neovim | `:qa` |
| `s` | n | Restore Session | Loads the persistence session for the current directory/branch |

### Flash.nvim

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<C-s>` | c | Toggle Flash Search | |
| `R` | o/x | Treesitter Search | |
| `S` | n/o/x | Treesitter jump | |
| `r` | o | Remote Flash | Operator-pending |
| `s` | n/x/o | Flash jump | |

### mini.ai

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `a` / `i` | o/x | Around / inside textobject | Prefix for textobject ids |
| `al` / `il` | o/x | Around / inside last textobject | |
| `an` / `in` | o/x | Around / inside next textobject | |
| `g[` / `g]` | n/o/x | Move to left / right edge of textobject | |

### mini.surround

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gsa` | n/x | Add surrounding | Visual: surround selection |
| `gsd` | n | Delete surrounding | Suffixes `l`/`n` for previous/next |
| `gsf` / `gsF` | n/o | Find right / left surrounding | Suffixes `l`/`n` for previous/next |
| `gsh` | n | Highlight surrounding | Suffix `l`/`n` |
| `gsr` | n | Replace surrounding | Suffix `l`/`n` |

### mini.pairs

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `(`, `[`, `{` | i | Open pair | Auto-close/insert |
| `)`, `]`, `}` | i | Close pair | Skip over existing close |
| `"`, `'`, `` ` `` | i | Close/open quote pair | |
| `<CR>` | i | MiniPairs `<CR>` | |
| `<BS>` | i | MiniPairs `<BS>` | |

### mini.diff

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gh` | n/x/o | Apply hunks / hunk range textobject | Operator/visual apply |
| `gH` | n/x | Reset hunks | Visual range reset |
| `[h` / `]h` | n/o/x | Previous / next hunk | |
| `[H` / `]H` | n/o/x | First / last hunk | |

### mini.move

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<M-h>` / `<M-l>` | n/x | Move line/selection left / right | |
| `<M-j>` / `<M-k>` | n/x | Move line/selection down / up | |

### mini.splitjoin

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gS` | n/x | Toggle arguments | Split/join arguments |

### mini.icons

No keymaps.

### nui.nvim

No keymaps (UI component dependency for Noice).

### noice.nvim

No keymaps (prettier top-aligned command-line popup; messages are shown as vim.notify notifications, search count is a floating badge next to the focused match).

### which-key.nvim

No keymaps (prefix popup is automatic; reads the same mapping `desc` labels as the Snacks keymap picker; floats at the bottom-left of the active window).

### lualine.nvim

No keymaps.

### catppuccin.nvim

No keymaps (colorschemes: `catppuccin-latte`, `catppuccin-frappe`, `catppuccin-macchiato`, `catppuccin-mocha`).

### tokyonight.nvim

No keymaps (colorschemes: `tokyonight-day`, `tokyonight-moon`, `tokyonight-night`, `tokyonight-storm`).

### solarized-osaka.nvim

No keymaps (colorschemes: `solarized-osaka`, `solarized-osaka-light`, `solarized-osaka-vivid`).

### mini.base16

No keymaps (base16 colorscheme engine; the `omarchy` palette is applied by `avokad.utils.omarchy` from the active Omarchy theme, and its bundled schemes are available via `:colorscheme`).

### mason.nvim

No keymaps (command: `:Mason`).

### mason-tool-installer.nvim

No keymaps (commands: `:MasonToolsInstall`, `:MasonToolsUpdate`, `:MasonToolsClean`, `:MasonToolsInstallSync`, `:MasonToolsUpdateSync`).

### nvim-lspconfig

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gd` | n | Go to definition | Buffer-local on LSP attach; shadows built-in `gd` (local declaration) on those buffers |
| `gI` | n | Go to implementation | Buffer-local on LSP attach; built-in `gri` also available |

### roslyn.nvim

No keymaps (enables the `roslyn` LSP client for C# and the `:Roslyn` command for solution targets).

### conform.nvim

No keymaps (format-on-save enabled; "Format buffer" is an unmapped action).

### nvim-lint

No keymaps (linting triggers on `BufWritePost`, `FileType`, `InsertLeave`).

### nvim-treesitter

No keymaps (commands: `:TSInstall`, `:TSUpdate`, `:TSUninstall`).

### blink.cmp

Keymaps from the `enter` preset (insert mode):

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<CR>` | i | Accept selected item | Falls back to newline when menu is closed |
| `<C-space>` | i | Show menu / toggle documentation | |
| `<C-e>` | i | Cancel / hide menu | Falls back to default mapping |
| `<Up>` / `<Down>` | i | Select previous / next item | |
| `<C-p>` / `<C-n>` | i | Select previous / next item | |
| `<Tab>` / `<S-Tab>` | i | Next / previous snippet placeholder | |
| `<C-b>` / `<C-f>` | i | Scroll documentation up / down | |

> [!NOTE]
> blink's `enter` preset also defines `<C-k>` for signature help, but blink's
> experimental signature module is disabled in `plugins/blink.lua`. Use the
> built-in LSP `<C-s>` signature help below instead.

Cmdline preset (command-line mode):

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<Tab>` | c | Show/insert or accept single item, then next | |
| `<S-Tab>` | c | Show/insert or accept single item, then previous | |
| `<C-space>` | c | Show menu | |
| `<C-n>` / `<Right>` | c | Select next item | |
| `<C-p>` / `<Left>` | c | Select previous item | |
| `<C-y>` | c | Accept selected item | |
| `<C-e>` | c | Cancel completion | |
| `<End>` | c | Hide menu | |

### friendly-snippets

No keymaps (snippets are auto-loaded by blink.cmp; use blink's `<Tab>`/`<S-Tab>` to jump in snippets).

### persistence.nvim

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>qd` | n | Don't save session on exit | Stops persistence for this Neovim session |
| `<leader>ql` | n | Restore last session | Most recently saved session (any directory) |
| `<leader>qs` | n | Restore session | Session for current directory and git branch |
| `<leader>qS` | n | Select session | Choose a saved session via `vim.ui.select` |

### render-markdown.nvim

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `<leader>um` | n | Toggle Markdown rendering | Global toggle (`:RenderMarkdown toggle`); use `:RenderMarkdown buf_toggle` for current buffer only |

## Neovim built-in keymaps

### LSP defaults

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `K` | n | Hover | Buffer-local on attached LSP buffers |
| `gra` | n/x | Code action | Global default |
| `gri` | n | Implementation | Global default; alternative `gI` above |
| `grn` | n | Rename | Global default |
| `grr` | n | References | Global default |
| `grt` | n | Type definition | Global default |
| `grx` | n | Run codelens | Global default |
| `gO` | n | Document symbol | Global default |
| `<C-s>` | i | Signature help | Global default; opens inside a method call. With multiple overloads, the popup shows `(1/N)` and `<C-s>` cycles through them. |

LSP also sets buffer-local `'tagfunc'`, so the built-in tag jumps `<C-]>`, `<C-w>]` and `<C-w>}` resolve definitions through LSP on attached buffers. `gx` handles LSP document links, and `an`/`in` fall back to LSP selection range when no Treesitter parser is active.

### Diagnostics navigation

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `[d` | n | Previous diagnostic | |
| `]d` | n | Next diagnostic | |
| `[D` | n | First diagnostic | |
| `]D` | n | Last diagnostic | |

### Commenting

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gc` | n/x/o | Toggle comment for motion/selection | Neovim built-in comment mappings |
| `gcc` | n | Toggle comment on current line | |

### Files and URLs

| Keymap | Mode | Action | Notes |
| --- | --- | --- | --- |
| `gx` | n | Open filepath/URI under cursor with the system handler | Built-in; also handles LSP `textDocument/documentLink` |

## Unmapped actions

| Action | Plugin | Keymap | Notes |
| --- | --- | --- | --- |
| Format buffer | conform.nvim | | Format-on-save is enabled |
| Lint buffer | nvim-lint | | Lints on write/read/insert-leave |
| Go to declaration | nvim-lspconfig | | |
| Go to type definition | nvim-lspconfig | | |
| Next/previous word reference | Snacks.nvim | | `Snacks.words.jump(1, true)` |
