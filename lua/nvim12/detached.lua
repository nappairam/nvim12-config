-- Keep servers alive when their UI is lost, and count the detached ones.
--
-- A Nvim server normally exits with its UI, so a closed terminal, a killed
-- pane or a dropped ssh session takes unsaved work with it. `:detach!` marks
-- the server as detachable so it survives that; it is set on every UIEnter.
--
-- Two consequences are handled here:
-- - Every plain `nvim` would then leave a server behind, including the empty
--   one started just to attach somewhere else. A server left without UI and
--   without content quits on UILeave instead.
-- - Surviving servers are invisible, so the statusline shows how many exist.
local instances = require('nvim12.instances')

local M = { count = 0 }

local function refresh()
  instances.list(function(servers)
    local found = 0
    for _, s in ipairs(servers) do
      if s.uis == 0 then found = found + 1 end
    end
    if found == M.count then return end
    M.count = found
    vim.cmd.redrawstatus({ bang = true })
  end)
end

function M.section()
  return M.count > 0 and ('detached:' .. M.count) or ''
end

--- Like :detach, without the client printing its "Detached from" hint
---
--- The hint is hard-coded in the UI client and :silent does not suppress it.
--- The client prints it only when the exit event carries the server address,
--- so send that event without one and close the channel. Closing alone leaves
--- the client frozen on screen; the event alone does nothing.
function M.detach()
  local uis = vim.api.nvim_list_uis()
  -- A mapping cannot tell which UI it was typed in
  if #uis ~= 1 then return vim.cmd.detach() end
  vim.rpcnotify(uis[1].chan, 'redraw', { 'error_exit', { 0 } })
  vim.defer_fn(function() pcall(vim.fn.chanclose, uis[1].chan) end, 50)
end

function M.setup()
  local group = vim.api.nvim_create_augroup('detached', { clear = true })
  vim.api.nvim_create_autocmd('UIEnter', {
    group = group,
    callback = function()
      vim.cmd('silent! detach!')
      refresh()
    end,
  })
  -- An instance left without UI and without content would only pile up
  vim.api.nvim_create_autocmd('UILeave', {
    group = group,
    callback = vim.schedule_wrap(function()
      if #vim.api.nvim_list_uis() == 0 and instances.is_empty() then vim.cmd('qall!') end
    end),
  })
  vim.api.nvim_create_autocmd('FocusGained', { group = group, callback = refresh })
  local timer = assert(vim.uv.new_timer())
  timer:start(30000, 30000, vim.schedule_wrap(refresh))
end

return M
