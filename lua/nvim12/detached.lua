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
local M = { count = 0 }

-- No UI attached, and not a headless instance (those never have one)
local EXPR = "empty(nvim_list_uis()) && index(v:argv, '--headless') < 0"

local function refresh()
  local pending, found = 0, 0
  local function done()
    pending = pending - 1
    if pending > 0 or found == M.count then return end
    M.count = found
    vim.cmd.redrawstatus({ bang = true })
  end
  for _, srv in ipairs(vim.fn.serverlist({ info = true })) do
    if not srv.own then
      pending = pending + 1
      vim.system(
        { vim.v.progpath, '--server', srv.addr, '--remote-expr', EXPR },
        { text = true, timeout = 2000 },
        vim.schedule_wrap(function(out)
          if out.code == 0 and vim.trim(out.stdout) == '1' then found = found + 1 end
          done()
        end)
      )
    end
  end
  if pending == 0 and M.count ~= 0 then
    M.count = 0
    vim.cmd.redrawstatus({ bang = true })
  end
end

function M.section()
  return M.count > 0 and ('detached:' .. M.count) or ''
end

-- Nothing worth keeping: only unnamed, empty buffers and no terminal
local function is_empty()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local bt = vim.bo[buf].buftype
    if bt == 'terminal' then return false end
    if vim.bo[buf].buflisted and bt == '' then
      if vim.api.nvim_buf_get_name(buf) ~= '' then return false end
      local lines = vim.api.nvim_buf_get_lines(buf, 0, 2, false)
      if #lines > 1 or lines[1] ~= '' then return false end
    end
  end
  return true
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
      if #vim.api.nvim_list_uis() == 0 and is_empty() then vim.cmd('qall!') end
    end),
  })
  vim.api.nvim_create_autocmd('FocusGained', { group = group, callback = refresh })
  local timer = assert(vim.uv.new_timer())
  timer:start(30000, 30000, vim.schedule_wrap(refresh))
end

return M
