--
-- VIM / NEOVIM
-- Personal (neo)vim configuration
--   language client configuration
--
-- file: ~/.config/nvim/lua/lsp.lua
-- v2.1 / 2024.11.10
--
-- (c) 2023 Bernd Busse
--

-- Setup autocomplete
vim.g.coq_settings = {
  auto_start = 'shut-up',
  keymap = {
    recommended = false,
    manual_complete = '',
    manual_complete_insertion_only = true,
  },
  clients = {
    tmux = { enabled = false },
    third_party = { enabled = true },
  },
  completion = {
    always = true,
    replace_prefix_threshold = 3,
    replace_prefix_threshold = 2,
  },
  display = {
    ghost_text = {
      enabled = true,
      highlight_group = 'Comment',
    },
    preview = {
      positions = {
        east = 1,
        north = 2,
        west = 3,
        south = 4,
      },
    },
  }
}

COQsources = COQsources or {}

local nimsuggestTypeMap = {
  skUnknown = nil,
  skParam = vim.lsp.protocol.CompletionItemKind.Variable,
  skGenericParam = vim.lsp.protocol.CompletionItemKind.TypeParameter,
  skTemp = vim.lsp.protocol.CompletionItemKind.Variable,
  skModule = vim.lsp.protocol.CompletionItemKind.Module,
  skType = vim.lsp.protocol.CompletionItemKind.Class,
  skVar = vim.lsp.protocol.CompletionItemKind.Variable,
  skLet = vim.lsp.protocol.CompletionItemKind.Variable,
  skConst = vim.lsp.protocol.CompletionItemKind.Constant,
  skResult = vim.lsp.protocol.CompletionItemKind.Variable,
  skProc = vim.lsp.protocol.CompletionItemKind.Function,
  skFunc = vim.lsp.protocol.CompletionItemKind.Function,
  skMethod = vim.lsp.protocol.CompletionItemKind.Method,
  skIterator = vim.lsp.protocol.CompletionItemKind.Function,
  skConverter = vim.lsp.protocol.CompletionItemKind.Function,
  skMacro = vim.lsp.protocol.CompletionItemKind.Function,
  skTemplate = vim.lsp.protocol.CompletionItemKind.Function,
  skField = vim.lsp.protocol.CompletionItemKind.Field,
  skEnumField = vim.lsp.protocol.CompletionItemKind.EnumMember,
  skForVar = vim.lsp.protocol.CompletionItemKind.Variable,
  skLabel = vim.lsp.protocol.CompletionItemKind.Text,
  skPackage = vim.lsp.protocol.CompletionItemKind.File
}

local nimsuggest = function(args, callback)
  local instance = vim.fn["nim#suggest#FindInstance"]()
  if next(instance) == nil then
    callback({ isIncomplete = true, items = {} })
    return
  end

  local startPos = vim.fn["nim#suggest#utils#FindIdentifierStart"]()
  local items = {}
  local opts = {
    on_data = function(reply)
      for k, v in pairs(reply) do
        local parts = vim.split(v, "\t", { trimempty = false })
        if parts[1] == "sug" then
          local docstr = "Type: `" .. parts[4] .. "`"
          if parts[8] and #parts[8] > 2 then
            docstr = docstr .. "\n\n" .. parts[8]:gsub("\\x0[aA]", "\n"):gsub('^"', ""):gsub('"$', "")
          end
          docstr = docstr .. "\n\n" .. parts[5] .. ":" .. parts[6] .. ":" .. parts[7]
          local value = vim.fn.matchstr(parts[3], [[\i\.\zs.*$]])
          local item = {
            label = parts[3],
            insertText = value,
            filterText = value,
            kind = nimsuggestTypeMap[parts[2]],
            detail = docstr,
            --labelDetails = { detail = "  # " .. parts[4] }
          }
          table.insert(items, item)
        end
      end
    end,
    on_end = function()
      callback({ isIncomplete = true, items = items })
    end,
    pos = args.pos
  }
  vim.fn["nim#suggest#utils#Query"]("sug", opts)

  --local cancel = function ()
  --end
  --return cancel
  return
end

COQsources["6f422ebe-32a5-11f1-a303-18c04d887fb5"] = {
  name = "NS",
  fn = nimsuggest,
}

-- nicer UI
vim.ui.input = function(opts, on_confirm)
  require('floating-input').input(opts, on_confirm, { boarder = "rounded" })
end

local coq = require('coq')

-- Extra completion sources
require('coq_3p') {
  { src = "codeium", short_name = "CO" },
}

-- Setup language servers
vim.lsp.config("ccls", coq.lsp_ensure_capabilities({
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda" },
  init_options = {
    cache = { directory = "/tmp/ccls-cache" },
  }
}))
vim.lsp.enable("ccls")

--lspconfig.denols.setup(coq.lsp_ensure_capabilities({}))
vim.lsp.config("ts_ls", coq.lsp_ensure_capabilities({}))
vim.lsp.config("biome", coq.lsp_ensure_capabilities({}))
vim.g.markdown_fenced_languages = {
  "ts=typescript"
}
vim.lsp.enable("ts_ls")
vim.lsp.enable("biome")

vim.lsp.config("pylsp", coq.lsp_ensure_capabilities({
  settings = {
    pylsp = {
      configurationSources = { "flake8" },
      plugins = {
        autopep8 = { enabled = false },
        flake8 = { enabled = true },
        jedi_completion = { enabled = true },
        jedi_definition = { enabled = true },
        jedi_hover = { enabled = true },
        jedi_references = { enabled = true },
        jedi_signature_help = { enabled = true },
        jedi_symbols = { enabled = true },
        mccabe = { enabled = false },
        pycodestyle = { enabled = false },
        pydocstyle = { enabled = false },
        pyflakes = { enabled = false },
        pylint = { enabled = false },
        rope_autoimport = { enabled = false },
        rope_completion = { enabled = false },
        yapf = { enabled = true },
      }
    }
  }
}))

vim.lsp.config("rust_analyzer", coq.lsp_ensure_capabilities({
  cmd = { "rustup", "run", "stable", "rust-analyzer" },
  settings = {
    ['rust-analyzer'] = {
      checkOnSave = false,
      completion = {
        autoimport = { enable = true },
        autoself = { enable = true },
        postfix = { enable = false },
      },
      diagnostics = { enable = true },
      hover = {
        actions = { enable = true },
      },
      lens = { enable = true },
      rustfmt = { overrideCommand = { "rustup", "run", "nightly", "rustfmt", "--", "--emit=stdout" } },
    }
  }
}))
vim.lsp.enable("rust_analyzer")

vim.lsp.config("wgsl_analyzer", coq.lsp_ensure_capabilities({
  command = "wgsl_analyzer",
  filetypes = { "wgsl" },
}))

-- vim:sw=2
