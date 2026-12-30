return {
  "echasnovski/mini.map",
  version = false,
  keys = {
    {
      "<leader>mm",
      function()
        require("mini.map").toggle()
      end,
      desc = "toggle document minimap",
    },
    {
      "<leader>mf",
      function()
        require("mini.map").toggle_focus()
      end,
      desc = "focus document minimap",
    },
  },
  config = function()
    local map = require("mini.map")
    map.setup({
      integrations = {
        map.gen_integration.builtin_search(),
        map.gen_integration.diagnostic(),
      },
      symbols = {
        encode = map.gen_encode_symbols.dot("4x2"),
        scroll_line = "█",
        scroll_view = "┃",
      },
      window = {
        side = "right",
        width = 10,
        winblend = 20,
        show_integration_count = false,
        -- Stay visible above zen-mode.nvim (zindex 40) and its backdrop (zindex 30)
        zindex = 45,
      },
    })
  end,
}
