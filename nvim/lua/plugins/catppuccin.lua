return {
  "catppuccin/nvim",
  name = "catppuccin",
  priority = 1000,
  config = function()
    require("catppuccin").setup({
      flavour = "mocha",
      integrations = {
        render_markdown = true,
        treesitter = true,
        neotree = true,
        telescope = { enabled = true },
        flash = true,
        ufo = true,
      },
      custom_highlights = function(colors)
        return {
          -- Separate bold vs. italic so prose emphasis is crisp and scannable
          -- (default Catppuccin Mocha colors both identical pink-red).
          ["@markup.strong"] = { fg = "#f5f7ff", bold = true },
          ["@markup.italic"] = { fg = colors.lavender, italic = true },
          ["@markup.strikethrough"] = { fg = colors.overlay1, strikethrough = true },

          -- Calm list markers so bullets/numbers support structure without shouting
          ["@markup.list"] = { fg = colors.overlay2 },
          ["@markup.list.markdown"] = { fg = colors.overlay2 },
          RenderMarkdownBullet = { fg = colors.overlay2 },

          -- Clear descending heading hierarchy (all bold, cool-to-warm progression)
          ["@markup.heading.1.markdown"] = { fg = colors.mauve, bold = true },
          ["@markup.heading.2.markdown"] = { fg = colors.blue, bold = true },
          ["@markup.heading.3.markdown"] = { fg = colors.teal, bold = true },
          ["@markup.heading.4.markdown"] = { fg = colors.peach, bold = true },
          ["@markup.heading.5.markdown"] = { fg = colors.lavender, bold = true },
          ["@markup.heading.6.markdown"] = { fg = colors.subtext1, bold = true },

          RenderMarkdownH1 = { fg = colors.mauve, bold = true },
          RenderMarkdownH1Bg = { bg = "#2b2540" },
          RenderMarkdownH2 = { fg = colors.blue, bold = true },
          RenderMarkdownH2Bg = { bg = "#232c40" },
          RenderMarkdownH3 = { fg = colors.teal, bold = true },
          RenderMarkdownH3Bg = { bg = "#213337" },
          RenderMarkdownH4 = { fg = colors.peach, bold = true },
          RenderMarkdownH4Bg = { bg = "#332a26" },
          RenderMarkdownH5 = { fg = colors.lavender, bold = true },
          RenderMarkdownH5Bg = { bg = colors.surface0 },
          RenderMarkdownH6 = { fg = colors.subtext1, bold = true },
          RenderMarkdownH6Bg = { bg = colors.surface0 },

          -- Subtle pills for inline code, clean math, quiet dividers and quotes
          ["@markup.raw.markdown_inline"] = { fg = colors.peach, bg = colors.surface0 },
          RenderMarkdownCodeInline = { fg = colors.peach, bg = colors.surface0 },
          RenderMarkdownCode = { bg = colors.mantle },
          RenderMarkdownMath = { fg = colors.sky },
          RenderMarkdownDash = { fg = colors.surface1 },
          ["@markup.quote"] = { fg = colors.subtext0, italic = true },
          RenderMarkdownQuote = { fg = colors.overlay1 },

          -- Clear, calm checkbox highlights
          RenderMarkdownUnchecked = { fg = colors.blue },
          RenderMarkdownChecked = { fg = colors.green },
          RenderMarkdownTodo = { fg = colors.peach },

          -- Softer active-row highlight so cursorline guides without feeling heavy
          CursorLine = { bg = "#242436" },

          -- Borderless padded Zen reading sheet (base sheet + invisible base padding ring on mantle desk)
          ZenBg = { bg = colors.mantle, fg = colors.mantle },
          ZenBorder = { fg = colors.base, bg = colors.base },

          -- Quiet Catppuccin styling for mini.map document minimap
          MiniMapNormal = { fg = colors.overlay0, bg = colors.mantle },
          MiniMapSymbolCount = { fg = colors.overlay1, bg = colors.mantle },
          MiniMapSymbolLine = { fg = colors.blue, bg = colors.mantle },
          MiniMapSymbolView = { fg = colors.surface2, bg = colors.mantle },
        }
      end,
    })
    vim.cmd.colorscheme("catppuccin")
  end,
}
