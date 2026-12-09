return {
  'actionshrimp/gitlad.nvim',
  dir = '~/code/mattjbray/gitlad.nvim',
  config = function()
    require('gitlad').setup {
      watcher = {
        auto_refresh = true,
        auto_refresh_debounce_ms = 1000,
      },
    }
  end,
  commands = { 'Gitlad' },
  keys = {
    { '<leader>gs', '<cmd>Gitlad<cr>', desc = 'Gitlad' },
  },
}
