local t_nvimrc = vim.api.nvim_create_augroup("nvimrc", { clear = true })

-- vimrc's ecru block fires this after its `highlight clear`, at startup
-- and whenever vimrc is re-sourced, so it must exist before vimrc runs.
vim.api.nvim_create_autocmd("ColorScheme", {
  group = t_nvimrc,
  pattern = "ecru",
  callback = function()
    vim.api.nvim_set_hl(0, "DiagnosticError", { link = "Comment" })
    vim.api.nvim_set_hl(0, "DiagnosticHint", { link = "Comment" })
    vim.api.nvim_set_hl(0, "DiagnosticInfo", { link = "Comment" })
    vim.api.nvim_set_hl(0, "DiagnosticOk", { link = "Comment" })
    vim.api.nvim_set_hl(0, "DiagnosticWarn", { link = "Comment" })
    local underline = { underline = true, sp = "#93A1A1" }
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineError", underline)
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineHint", underline)
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineInfo", underline)
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineOk", underline)
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineWarn", underline)
  end,
})

vim.cmd.source("~/.vimrc")

vim.g.editorconfig = false

if vim.fn.exists("&winborder") == 1 then
  vim.o.winborder = "single"
end

vim.api.nvim_create_autocmd("BufReadPost", {
  group = t_nvimrc,
  pattern = { "*/nvim/init.lua", "init.local.lua", "*/plugin/*.lua" },
  callback = function(_)
    vim.bo.keywordprg = ":help"
    vim.b.dispatch = ":Runtime %:p"
  end,
})

vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
})

-- solarized8 defines no Diagnostic* groups, so give them the terminal's
-- accents instead of nvim's defaults. Floats take Pmenu's background
-- instead of nvim's blue-grey.
vim.api.nvim_create_autocmd("ColorScheme", {
  group = t_nvimrc,
  pattern = "solarized8*",
  callback = function()
    vim.api.nvim_set_hl(0, "DiagnosticError", { fg = "#DA2825" })
    vim.api.nvim_set_hl(0, "DiagnosticWarn", { fg = "#8F6C00" })
    vim.api.nvim_set_hl(0, "DiagnosticInfo", { fg = "#217D76" })
    vim.api.nvim_set_hl(0, "DiagnosticHint", { fg = "#2076B2" })
    vim.api.nvim_set_hl(0, "DiagnosticOk", { fg = "#687800" })
    vim.api.nvim_set_hl(
      0,
      "DiagnosticUnderlineError",
      { underline = true, sp = "#DA2825" }
    )
    vim.api.nvim_set_hl(
      0,
      "DiagnosticUnderlineWarn",
      { underline = true, sp = "#8F6C00" }
    )
    vim.api.nvim_set_hl(
      0,
      "DiagnosticUnderlineInfo",
      { underline = true, sp = "#217D76" }
    )
    vim.api.nvim_set_hl(
      0,
      "DiagnosticUnderlineHint",
      { underline = true, sp = "#2076B2" }
    )
    vim.api.nvim_set_hl(
      0,
      "DiagnosticUnderlineOk",
      { underline = true, sp = "#687800" }
    )
    vim.api.nvim_set_hl(0, "NormalFloat", { link = "Pmenu" })
  end,
})

if vim.lsp and vim.lsp.config and vim.lsp.enable then
  local servers = {}

  if vim.fn.executable("lua-language-server") == 1 then
    vim.lsp.config("lua_ls", {
      cmd = { "lua-language-server" },
      root_markers = { ".git" },
      settings = {
        Lua = {
          runtime = {
            version = "LuaJIT",
          },
          diagnostics = {
            globals = { "vim", "hs" },
          },
          workspace = {
            library = {
              vim.env.VIMRUNTIME,
              "${3rd}/luv/library",
            },
            checkThirdParty = false,
          },
          telemetry = {
            enable = false,
          },
        },
      },
    })
    table.insert(servers, "lua_ls")
  end

  if vim.fn.executable("ruby-lsp") == 1 then
    table.insert(servers, "ruby_lsp")
  end

  if vim.fn.executable("typescript-language-server") == 1 then
    table.insert(servers, "ts_ls")
  end

  if #servers > 0 then
    vim.lsp.enable(servers)
  end
end

local t_lsp = vim.api.nvim_create_augroup("t_lsp", { clear = true })

vim.api.nvim_create_autocmd("DiagnosticChanged", {
  group = t_lsp,
  callback = function(args)
    if args.buf == vim.api.nvim_get_current_buf() then
      local close_loclist_if_empty = function()
        if #vim.fn.getloclist(0) == 0 then
          vim.cmd.lclose()
        end
      end

      vim.diagnostic.setloclist({ open = false })
      vim.schedule(close_loclist_if_empty)
    end
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = t_lsp,
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client then
      return
    end

    -- Disable any LSP per-buffer by setting b:disable_{name}, e.g.:
    --   lua: vim.b.disable_ruby_lsp = true
    --   vimscript: let b:disable_ruby_lsp = 1
    local bufnr = args.buf
    local is_disabled = vim.b[bufnr]["disable_" .. client.name]
    if is_disabled then
      vim.lsp.buf_detach_client(bufnr, args.data.client_id)
      return
    end

    local supports = function(method)
      return client:supports_method(method, bufnr)
    end

    local map = function(keys, lsp_function, description)
      vim.keymap.set(
        "n",
        keys,
        lsp_function,
        { buffer = bufnr, desc = "LSP: " .. description }
      )
    end

    if supports("textDocument/completion") then
      vim.bo[bufnr].omnifunc = "v:lua.vim.lsp.omnifunc"
      vim.bo[bufnr].completefunc = "v:lua.vim.lsp.omnifunc"
    end

    if supports("textDocument/definition") then
      map("gd", vim.lsp.buf.definition, "Go to definition")
    end

    if supports("textDocument/declaration") then
      map("gD", vim.lsp.buf.declaration, "Go to declaration")
    end

    -- Override `<Plug>(ale_lint)` from vimrc
    map("`==", function()
      vim.diagnostic.setloclist({ open = true })
    end, "Show diagnostics in location list")

    -- Override `<Plug>(ale_hover)` from vimrc
    if supports("textDocument/hover") then
      map("`=?", vim.lsp.buf.hover, "Hover documentation")
    end

    -- Override `<Plug>(ale_fix)` from vimrc. Lua formatting goes through
    -- stylua via ALE, so skip lua_ls here.
    if client.name ~= "lua_ls" and supports("textDocument/formatting") then
      map("`=<CR>", vim.lsp.buf.format, "Format buffer")
    end

    -- LSP-era equivalent of the vimrc `<C-]>` workaround: temporarily clear
    -- `tagfunc` so `:tag` falls through to ctags instead of the LSP handler.
    map("g]", function()
      local cword = vim.fn.expand("<cword>")
      local saved_tagfunc = vim.bo[bufnr].tagfunc

      vim.bo[bufnr].tagfunc = ""
      local ok, err = pcall(vim.cmd.tag, cword)
      vim.bo[bufnr].tagfunc = saved_tagfunc

      if not ok then
        vim.notify(err, vim.log.levels.ERROR)
      end
    end, "Tag jump (ctags)")
  end,
})

-- A broken local file reports itself instead of aborting startup.
local function source_local(path)
  if vim.fn.filereadable(path) == 0 then
    return
  end

  local chunk, load_error = loadfile(path)
  if not chunk then
    vim.notify(path .. ": " .. load_error, vim.log.levels.ERROR)
    return
  end

  local ok, run_error = pcall(chunk)
  if not ok then
    vim.notify(path .. ": " .. run_error, vim.log.levels.ERROR)
  end
end

source_local(vim.fn.expand("~/.config/nvim/init.local.lua"))
source_local(".git/safe/../../init.local.lua")
