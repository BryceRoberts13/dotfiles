return {
  "brianhuster/live-preview.nvim",
  cmd = "LivePreview",
  ft = { "markdown", "quarto", "html" },
  keys = {
    {
      "<leader>mp",
      function()
        local lp = require("livepreview")
        if lp.is_running() then
          vim.cmd("LivePreview close")
        else
          vim.cmd("LivePreview start")
        end
      end,
      desc = "toggle live browser markdown preview",
    },
  },
  config = function()
    require("livepreview.config").set({
      port = 5500,
      browser = "default",
      dynamic_root = true,
      sync_scroll = true,
      picker = "telescope",
    })
  end,
}
