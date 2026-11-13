-- Preview .md/.markdown via mdkite.nvim: mermaid/flowchart support, live update via SSE,
-- dan satu tab browser yang di-reuse (takeover mode) — bukan tab basi tiap start.
-- Preview .html/.adoc/.svg tetap dipegang live-preview.nvim (lihat lua/plugins/init.lua);
-- routing antara keduanya ada di lua/Hpipone/preview.lua.
return {
  {
    "selimacerbas/mdkite.nvim",
    dependencies = { "selimacerbas/kitehost.nvim" },
    ft = "markdown",
    config = function()
      -- instance_mode "takeover" = satu server, satu tab browser yang dipakai ulang;
      -- port 0 = auto (8421 untuk takeover, biar gak bentrok sama port 5500 live-preview)
      require("mdkite").setup({
        instance_mode = "takeover",
        port = 0,
        open_browser = true,
        default_theme = "dark",
      })
    end,
  },
}
