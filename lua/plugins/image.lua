-- Render image di Neovim lewat kitty graphics protocol.
-- Terminal: kitty di dalam tmux, jadi tmux butuh `set -g allow-passthrough on`
-- (tmux >= 3.3; sudah ditambahkan ke ~/.tmux.conf).
-- processor magick_cli menerima ImageMagick v6/v7; mesin ini punya GraphicsMagick
-- (convert/identify) yang menjalankan perintah yang sama (identify -format, convert x png:out).
return {
  {
    "3rd/image.nvim",
    -- rock `magick` tidak dipakai (processor = magick_cli); mencegah build gagal
    build = false,
    -- harus siap sebelum buffer pertama dibaca; VeryLazy melewatkan hijack
    -- saat nvim dibuka langsung dengan file gambar sebagai argumen
    lazy = false,
    opts = {
      backend = "kitty",
      processor = "magick_cli",
      integrations = {
        markdown = {
          enabled = true,
          clear_in_insert_mode = false,
          download_remote_images = true,
          only_render_image_at_cursor = false,
          only_render_image_at_cursor_mode = "popup",
          floating_windows = false,
          filetypes = { "markdown", "vimwiki" },
        },
        asciidoc = {
          enabled = true,
          clear_in_insert_mode = false,
          download_remote_images = true,
          only_render_image_at_cursor = false,
          only_render_image_at_cursor_mode = "popup",
          floating_windows = false,
          filetypes = { "asciidoc", "adoc" },
        },
        neorg = {
          enabled = true,
          filetypes = { "norg" },
        },
        rst = {
          enabled = true,
        },
        typst = {
          enabled = true,
          filetypes = { "typst" },
        },
        html = {
          enabled = false,
        },
        css = {
          enabled = false,
        },
      },
      max_width = nil,
      max_height = nil,
      max_width_window_percentage = nil,
      max_height_window_percentage = 50,
      scale_factor = 1.0,
      kitty_direct_chunk_size = 4096,
      window_overlap_clear_enabled = false,
      window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "snacks_notif", "scrollview", "scrollview_sign" },
      editor_only_render_when_focused = false,
      tmux_show_only_in_active_window = false,
      hijack_file_patterns = { "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.avif" },
    },
  },
}
