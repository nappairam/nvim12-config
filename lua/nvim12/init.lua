require('nvim12.options')
require('nvim12.keymaps')
require('nvim12.diagnostics')
require('nvim12.autocmds')
require('nvim12.detached').setup()
require('nvim12.instances').setup()

vim.cmd.colorscheme('habamax')

vim.opt.messagesopt:append({ 'timeout:5000', 'maxheight:50' })

require('vim._core.ui2').enable({
  enable = true,
  msg = {
    targets = {
      default = 'msg',
      empty = 'cmd',
      bufwrite = 'msg',
      confirm = 'cmd',
      emsg = 'pager',
      echo = 'msg',
      echomsg = 'msg',
      echoerr = 'pager',
      completion = 'cmd',
      list_cmd = 'pager',
      lua_error = 'pager',
      lua_print = 'msg',
      progress = 'msg',
      rpc_error = 'pager',
      quickfix = 'msg',
      search_cmd = 'cmd',
      search_count = 'cmd',
      shell_cmd = 'pager',
      shell_err = 'pager',
      shell_out = 'pager',
      shell_ret = 'msg',
      undo = 'msg',
      verbose = 'pager',
      wildlist = 'cmd',
      wmsg = 'msg',
      typed_cmd = 'msg',
    },
    dialog = {
      height = 0.5,
    },
    msg = {
      height = 0.3,
    },
    pager = {
      height = 0.5,
    },
  },
})

