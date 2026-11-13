-- Sesi live preview: satu server = satu file.
-- Plugin (live-preview.nvim) dijalankan dengan path eksplisit supaya tidak
-- jatuh ke buffer lain yang kebetulan didukung (perilaku `:LivePreview start`
-- tanpa argumen), dan server lama selalu ditutup dulu supaya tab browser tidak
-- menyajikan isi file lama.
local M = {}

local api = vim.api

local state = { buf = nil, file = nil, pending = false }

local function plugin()
  local ok, lp = pcall(require, "livepreview")
  return ok and lp or nil
end

-- pakai deteksi ekstensi milik plugin agar daftar filetype tidak pernah melenceng
local function supported_file(name)
  local ok, utils = pcall(require, "livepreview.utils")
  if not ok or not utils.supported_filetype then
    return nil
  end
  return utils.supported_filetype(name)
end

-- Routing preview: .md dipisah dari live-preview.nvim supaya bug mermaid +
-- tab browser milik live-preview (issue #312/#338) tidak lagi menyentuh markdown.
-- Markdown → mdkite.nvim (SSE, takeover tab, mermaid penuh); sisanya → live-preview.
local function is_markdown(file)
  return file:match("%.md$") ~= nil or file:match("%.markdown$") ~= nil
end

--- Path absolut buffer, nil kalau buffer bukan file.
function M.file(buf)
  buf = buf or api.nvim_get_current_buf()
  if not api.nvim_buf_is_valid(buf) then
    return nil
  end
  local name = api.nvim_buf_get_name(buf)
  if name == "" then
    return nil
  end
  return vim.fs.normalize(vim.fn.fnamemodify(name, ":p"))
end

--- Filetype yang didukung plugin (markdown, html, asciidoc, svg).
function M.supported(buf)
  local file = M.file(buf)
  return file and supported_file(file) or nil
end

function M.running()
  local lp = plugin()
  return lp ~= nil and lp.is_running()
end

--- Tutup server dan lupakan sesi.
function M.close()
  state.pending = false
  local lp = plugin()
  if lp and lp.is_running() then
    pcall(lp.close)
  end
  state.buf, state.file = nil, nil
end

local function start_now(buf, file)
  if not api.nvim_buf_is_valid(buf) or not vim.uv.fs_stat(file) then
    return
  end

  vim.cmd("LivePreview start " .. vim.fn.fnameescape(file))
  state.buf, state.file = buf, file

  -- Plugin hanya mengirim isi buffer saat TextChanged, sedangkan halaman awal
  -- dibaca dari disk. Dorong isi buffer sekali (dua kali untuk browser yang
  -- lambat buka) supaya preview langsung sama dengan yang ada di buffer.
  for _, delay in ipairs({ 1000, 3000 }) do
    vim.defer_fn(function()
      if not M.running() or state.file ~= file or state.buf ~= buf then
        return
      end
      if not api.nvim_buf_is_loaded(buf) or api.nvim_get_current_buf() ~= buf then
        return
      end
      api.nvim_exec_autocmds("TextChanged", { buffer = buf })
    end, delay)
  end
end

--- Mulai/ulang preview untuk buffer ini.
function M.start(buf)
  buf = buf or api.nvim_get_current_buf()
  local file = M.file(buf)

  if file and is_markdown(file) then
    local ok, mdkite = pcall(require, "mdkite")
    if not ok or not mdkite then
      vim.notify("preview .md butuh mdkite.nvim — jalankan :Lazy sync", vim.log.levels.WARN)
      return
    end
    -- toggle() milik mdkite sudah handle state server & tab takeover sendiri
    mdkite.toggle()
    return
  end

  if not file or not supported_file(file) then
    vim.notify("live preview: .md lewat mdkite; .html/.adoc/.svg lewat live-preview", vim.log.levels.WARN)
    return
  end

  if M.running() then
    -- server:close() di plugin asinkron; beri waktu port dilepas sebelum bind lagi
    M.close()
    state.pending = true
    vim.defer_fn(function()
      if not state.pending then
        return
      end
      state.pending = false
      if M.running() then
        return
      end
      start_now(buf, file)
    end, 250)
    return
  end

  start_now(buf, file)
end

--- Preview dianggap punya buffer: tekan lagi berarti matikan.
function M.toggle(buf)
  buf = buf or api.nvim_get_current_buf()
  local file = M.file(buf)
  if file and is_markdown(file) then
    -- .md selalu jalur mdkite, apapun status live-preview
    return M.start(buf)
  end
  if M.running() and state.buf == buf then
    M.close()
    return
  end
  M.start(buf)
end

--- Autocmd: bersihkan server saat file yang di-preview dihapus/di-wipe.
function M.setup()
  local group = api.nvim_create_augroup("HpiponeLivePreview", { clear = true })

  api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = group,
    callback = function(args)
      if state.buf == args.buf then
        M.close()
      end
    end,
  })
end

return M
