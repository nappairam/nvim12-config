# nvim12

Neovim configuration for Nvim 0.13+, built on the builtin plugin manager
(`vim.pack`), builtin LSP client and [mini.nvim](https://github.com/nvim-mini/mini.nvim).

## Install

```lua
-- ~/.config/nvim/init.lua
vim.loader.enable()
vim.pack.add({ 'https://github.com/nappairam/nvim12-config' })
require('nvim12')
```

Update with `:packupdate`. A notification reports each plugin that changed.

## Instances: detach and reattach

Every instance survives the loss of its UI (closed terminal, killed pane,
dropped ssh), so unsaved work is not lost. An instance with nothing in it
quits by itself when its UI goes away.

| Key / command | Action |
|---|---|
| `ZD` | Detach: close the UI, keep the instance running |
| `ZC`, `:Instances` | Pick another running instance and move to it |
| `ZR` | Restart the instance, keeping the UI (builtin) |
| `:q`, `:qa` | Really quit |
| `ZZ`, `ZQ` | Disabled |

Starting `nvim` without arguments while other instances run opens the same
picker. Instances in the current directory come first, marked `*`, then the
closest paths.

| Key in picker | Action |
|---|---|
| `<CR>` | Attach to the instance |
| `<C-d>` | Quit the instance (refused if it has unsaved changes) |
| `<Esc>` | Stay in the current instance |

The statusline shows `detached:N` while instances run without a UI.

## Key mappings

Leader is `<Space>`.

### Editing

| Key | Mode | Action |
|---|---|---|
| `jk` | i | Exit insert mode |
| `;` | n, v | Command line (`:`) |
| `H` / `L` | n, v | Line start / end |
| `W` | n | Save file |
| `+` / `-` | n | Increment / decrement |
| `>` / `<` | v | Indent and keep the selection |
| `<leader>=` | n | Indent the entire file |
| `<leader>d` | n, v | Delete without yanking |
| `gJ` | v | Join lines |
| `u`, `U` | v | Disabled |
| `<Esc>` | t | Exit terminal mode |

### Buffers and files

| Key | Action |
|---|---|
| `X`, `bn` | Next buffer |
| `bp` | Previous buffer |
| `bd` | Close buffer |
| `<leader>e` | File explorer (mini.files) |
| `<leader>f` | Pick files |
| `<leader>b` | Pick buffers |
| `<leader>/` | Live grep |
| `<leader>'` | Resume the last picker |
| `<leader>v` | Recent files |

### Code navigation

| Key | Action |
|---|---|
| `gd`, `grd` | Go to definition |
| `grD` | Go to declaration |
| `grr` | References |
| `<leader>s` / `<leader>S` | Document / workspace symbols |
| `gt`, `<C-]>` | Go to tag, with a list when ambiguous |
| `[[` / `]]` | Previous / next section, centered |

### Completion (blink.cmp)

The menu opens while typing, in insert mode and on the command line.

| Key | Action |
|---|---|
| `<Tab>` | Accept the selected item |
| `<C-n>` / `<C-p>`, `<Down>` / `<Up>` | Select next / previous |
| `<C-e>` | Close the menu |
| `<C-space>` | Open the menu, or show documentation |
| `<C-k>` | Toggle signature help |
| `<C-x><C-l>`, `<C-x><C-f>`, `<C-x>s` | Builtin line / file / spelling completion |

### Multicursor (builtin)

`Q` and `]C` / `[C` are left unmapped for it.

| Key | Action |
|---|---|
| `Q` | Add a cursor; in visual mode, one per selected line |
| `zq{motion}` | Add cursors over a motion |
| `q=` | Follow mode |
| `]C` / `[C` | Jump between cursors |
| `g<C-a>` | Number the cursors |
| `<C-L>` | Clear the cursors |
| `gQ` | Restore the last cursors |

### Claude Code

| Key | Action |
|---|---|
| `<leader>ac` | Toggle Claude |
| `<leader>af` | Focus Claude |
| `<leader>ar` / `<leader>aC` | Resume / continue a session |
| `<leader>am` | Select model |
| `<leader>ab` | Add the buffer |
| `<leader>as` | Send the selection (visual), add file from tree (normal) |
| `<leader>aa` / `<leader>ad` | Accept / deny a diff |
