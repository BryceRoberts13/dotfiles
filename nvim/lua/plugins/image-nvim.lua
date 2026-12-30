-- Real PNG/SVG in buffers (Kitty / WezTerm / Ghostty graphics protocol, or Sixel, etc.).
-- render-markdown.nvim only draws icons for `![](...)`; it does not display image pixels.
-- @see https://github.com/3rd/image.nvim
-- @see https://github.com/meanderingprogrammer/render-markdown.nvim#images
return {
  "3rd/image.nvim",
  build = false,
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  ft = { "markdown", "quarto" },
  opts = {
    backend = "kitty",
    processor = "magick_cli",
    integrations = {
      markdown = {
        enabled = true,
        clear_in_insert_mode = true,
        download_remote_images = false,
        only_render_image_at_cursor = true,
        only_render_image_at_cursor_mode = "popup",
        filetypes = { "markdown", "quarto" },
        floating_windows = false,
      },
    },
    max_height_window_percentage = 50,
  },
}
