-- Other running Nvim servers: list, attach to, quit
local M = {}

local EXPR = "json_encode(#{uis: len(nvim_list_uis()), cwd: getcwd(), headless: index(v:argv, '--headless') >= 0,"
  .. ' bufs: map(getbufinfo(#{buflisted: 1}), {_, b -> #{name: b.name, changed: b.changed}})})'

-- Number of leading path components two directories share
local function shared_depth(a, b)
  local pa, pb, n = vim.split(a, '/', { plain = true }), vim.split(b, '/', { plain = true }), 0
  while pa[n + 1] and pa[n + 1] == pb[n + 1] do
    n = n + 1
  end
  return n
end

--- Query all other servers in the background
---@param cb fun(servers: table[]) Same directory first, then closest path, detached, most recently used
function M.list(cb)
  local servers, pending = {}, 0
  local here = vim.fn.getcwd()
  local function done()
    pending = pending - 1
    if pending > 0 then return end
    for _, s in ipairs(servers) do
      s.here, s.depth = s.cwd == here, shared_depth(s.cwd, here)
    end
    table.sort(servers, function(a, b)
      if a.here ~= b.here then return a.here end
      if a.depth ~= b.depth then return a.depth > b.depth end
      if (a.uis == 0) ~= (b.uis == 0) then return a.uis == 0 end
      return a.active > b.active
    end)
    cb(servers)
  end
  for _, srv in ipairs(vim.fn.serverlist({ info = true })) do
    if not srv.own then
      pending = pending + 1
      vim.system(
        { vim.v.progpath, '--server', srv.addr, '--remote-expr', EXPR },
        { text = true, timeout = 2000 },
        vim.schedule_wrap(function(out)
          local ok, info = pcall(vim.json.decode, out.stdout or '')
          -- Headless instances never have a UI and are not meant to be attached to
          if out.code == 0 and ok and info.headless == 0 then
            info.addr, info.pid, info.active = srv.addr, srv.pid, srv.active
            servers[#servers + 1] = info
          end
          done()
        end)
      )
    end
  end
  if pending == 0 then vim.schedule(function() cb(servers) end) end
end

--- Nothing worth keeping: only unnamed, empty buffers and no terminal
function M.is_empty()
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

local function to_items(servers)
  local items = {}
  for _, s in ipairs(servers) do
    local names, changed = {}, false
    for _, b in ipairs(s.bufs) do
      changed = changed or b.changed == 1
      if b.name ~= '' then names[#names + 1] = vim.fs.basename(b.name) end
    end
    local bufs = names[1] or '[No Name]'
    if #names > 1 then bufs = ('%s +%d more'):format(bufs, #names - 1) end
    items[#items + 1] = {
      text = ('%s %s  %s  %s%s'):format(
        s.here and '*' or ' ',
        s.uis == 0 and '○ detached' or '● attached',
        vim.fn.fnamemodify(s.cwd, ':~'),
        bufs,
        changed and '  [+]' or ''
      ),
      addr = s.addr,
    }
  end
  return items
end

---@param opts? { quiet?: boolean } `quiet`: say nothing if no other instance runs
function M.pick(opts)
  opts = opts or {}
  M.list(function(servers)
    if #servers == 0 then
      if not opts.quiet then vim.notify('No other Nvim instances') end
      return
    end
    local pick = require('mini.pick')
    local function quit()
      local item = (pick.get_picker_matches() or {}).current
      if not item then return end
      local cmd = { vim.v.progpath, '--server', item.addr, '--remote-send', '<Cmd>qa<CR>' }
      vim.system(cmd, { timeout = 2000 }, function()
        vim.defer_fn(function()
          M.list(function(left)
            for _, s in ipairs(left) do
              if s.addr == item.addr then vim.notify('Instance has unsaved changes, not closed', vim.log.levels.WARN) end
            end
            if pick.is_picker_active() then pick.set_picker_items(to_items(left)) end
          end)
        end, 300)
      end)
    end
    pick.start({
      source = {
        name = 'Nvim instances',
        items = to_items(servers),
        choose = function(item)
          vim.schedule(function() vim.cmd.connect(item.addr) end)
        end,
      },
      mappings = { quit_instance = { char = '<C-d>', func = quit } },
    })
  end)
end

-- Started as plain `nvim`: no file, command or other arguments
local function plain_start()
  if vim.v.startreason ~= 'normal' or vim.fn.argc() > 0 or not M.is_empty() then return false end
  local argv, i = vim.v.argv, 2
  while argv[i] do
    if argv[i] == '-u' then
      i = i + 1
    elseif argv[i] ~= '--embed' then
      return false
    end
    i = i + 1
  end
  return true
end

function M.setup()
  vim.api.nvim_create_user_command('Instances', function() M.pick() end, { desc = 'Attach to or quit a running Nvim' })
  vim.api.nvim_create_autocmd('UIEnter', {
    group = vim.api.nvim_create_augroup('instances', { clear = true }),
    once = true,
    callback = function()
      if plain_start() then M.pick({ quiet = true }) end
    end,
  })
end

return M
