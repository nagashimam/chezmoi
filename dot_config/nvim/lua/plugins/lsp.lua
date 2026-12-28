return {
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      { "mason-org/mason.nvim", opts = {} },
      {
        "mason-org/mason-lspconfig.nvim",
        opts = {
          ensure_installed = {
            "vtsls",
            "vue_ls",
            "html",
            "cssls",
            "emmet_language_server",
            "gopls",
            "lua_ls",
            "eslint",
            "jsonls",
            "marksman",
          },
        },
      },
    },
    config = function()
      local ok, mason_registry = pcall(require, "mason-registry")

      -- Helper to resolve @vue/typescript-plugin path safely
      local function get_vue_plugin_path()
        if ok and mason_registry.is_installed("vue-language-server") then
          return mason_registry
            .get_package("vue-language-server")
            :get_install_path() .. "/node_modules/@vue/language-server"
        end
        return ""
      end

      -- Vue Hybrid Mode configuration:
      -- vtsls handles TS/JS inside .vue SFCs via @vue/typescript-plugin
      vim.lsp.config("vtsls", {
        filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
        settings = {
          vtsls = {
            tsserver = {
              globalPlugins = {
                {
                  name = "@vue/typescript-plugin",
                  location = get_vue_plugin_path(),
                  languages = { "vue" },
                  configNamespace = "typescript",
                  enableForWorkspaceTypeScriptVersions = true,
                },
              },
            },
          },
        },
      })

      -- vue_ls handles template and styles only (Hybrid mode)
      vim.lsp.config("vue_ls", {
        init_options = {
          vue = { hybridMode = true },
        },
      })

      -- HTML LSP (also supports chezmoi Go-template files)
      vim.lsp.config("html", {
        filetypes = { "html", "gotmpl", "gohtmltmpl" },
      })

      -- CSS LSP
      vim.lsp.config("cssls", {})

      -- Emmet LSP (HTML/CSS/Vue abbreviations)
      vim.lsp.config("emmet_language_server", {})

      -- Go LSP
      vim.lsp.config("gopls", {})

      -- Lua LSP (configured alongside lazydev.nvim)
      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            workspace = {
              checkThirdParty = false,
            },
            telemetry = { enable = false },
          },
        },
      })

      -- ESLint LSP
      vim.lsp.config("eslint", {})

      -- JSON LSP
      vim.lsp.config("jsonls", {})

      -- Markdown LSP
      vim.lsp.config("marksman", {})

      -- Markdown formatter and linter
      vim.lsp.config("rumdl", {
        cmd = { "rumdl", "server" },
        filetypes = { "markdown" },
        root_markers = { ".git", ".rumdl.toml", "rumdl.toml" },
        init_options = {
          enableLinkCompletions = false,
          enableLinkNavigation = false,
          enableSymbols = false,
        },
      })
      if vim.fn.executable("rumdl") == 1 then
        vim.lsp.enable("rumdl")
      end

      -- Vue HTML Bridge LSP (Markuplint diagnostics & hover for .vue templates)
      vim.lsp.config("vue_html_bridge", {
        cmd = { "vue-html-bridge-language-server", "--stdio" },
        filetypes = { "vue" },
        root_markers = { ".vue-html-bridge.json", "package.json", "tsconfig.json", ".git" },
        init_options = {
          workspaceTrusted = true,
        },
      })
      if vim.fn.executable("vue-html-bridge-language-server") == 1 then
        vim.lsp.enable("vue_html_bridge")
      end

      -- Keymaps and Format on Save on LspAttach
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local bufnr = args.buf
          local map = function(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = "LSP: " .. desc })
          end

          -- Jump mappings are defined centrally in navigation.lua (]D, ]t, ]i, ]r, ]d, ]e)
          -- Code action mappings (<leader>l...)
          map("K", vim.lsp.buf.hover, "Hover Document")
          map("<leader>lr", vim.lsp.buf.rename, "Rename Symbol")
          map("<leader>la", vim.lsp.buf.code_action, "Code Action")

          -- Manual Format
          map("<leader>lf", function()
            vim.lsp.buf.format({
              timeout_ms = 1000,
              filter = function(client)
                return client.name == "rumdl"
              end,
            })
          end, "Format Buffer")

          -- Format & Save
          map("<leader>ls", function()
            vim.lsp.buf.format({
              timeout_ms = 1000,
              filter = function(client)
                return client.name == "rumdl"
              end,
            })
            vim.cmd.write()
          end, "Format & Save")

          -- Format on Save (autocmd)
          vim.api.nvim_create_autocmd("BufWritePre", {
            buffer = bufnr,
            callback = function()
              if vim.bo[bufnr].filetype ~= "markdown"
                or #vim.lsp.get_clients({ bufnr = bufnr, name = "rumdl" }) == 0 then
                return
              end
              vim.lsp.buf.format({
                bufnr = bufnr,
                timeout_ms = 1000,
                filter = function(client)
                  return client.name == "rumdl"
                end,
              })
            end,
          })
        end,
      })
    end,
  },
}
