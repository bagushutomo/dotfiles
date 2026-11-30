local o = vim.opt
vim.g.mapleader = ' '          -- space is the leader key
o.expandtab = true             -- spaces, not tabs
o.shiftwidth = 2               -- 2 spaces per indent level
o.number = true                -- absolute number on the cursor line, relative elsewhere
o.relativenumber = true        -- relative line numbers for fast jumps
o.ignorecase = true            -- search is case-insensitive by default
o.smartcase = true             -- case-sensitive only if i type a capital
o.clipboard = 'unnamedplus'    -- share the system clipboard

-- WSL: use the Windows clipboard. wsl.conf has appendWindowsPath=false, so call
-- clip.exe / powershell.exe by full path instead of relying on PATH.
if vim.fn.has('wsl') == 1 then
  local win = '/mnt/c/Windows/System32/'
  local paste = win .. 'WindowsPowerShell/v1.0/powershell.exe -NoLogo -NoProfile -c '
    .. '[Console]::Out.Write($(Get-Clipboard -Raw).tostring().replace("`r", ""))'
  vim.g.clipboard = {
    name = 'WslClipboard',
    copy = { ['+'] = win .. 'clip.exe', ['*'] = win .. 'clip.exe' },
    paste = { ['+'] = paste, ['*'] = paste },
    cache_enabled = 0,
  }
end
o.scrolloff = 16               -- keep cursor away from the screen edge
o.undofile = true              -- persistent undo across sessions
o.mouse = ''                   -- no mouse in nvim; also lets Herdr keep host mouse capture off so Escape isn't swallowed

