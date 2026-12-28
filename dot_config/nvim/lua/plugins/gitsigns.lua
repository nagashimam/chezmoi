-- Tracks the active gitsigns base across buffers so <leader>gD defaults to it.
local current_base = nil

return {
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "" },
        topdelete = { text = "" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
      },
      on_attach = function(bufnr)
        local gs = package.loaded.gitsigns
        local map = function(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc })
        end

        local function prompt_base(prompt, default, on_submit)
          vim.ui.input({ prompt = prompt, default = default }, function(input)
            if input == nil then
              return
            end
            on_submit(vim.trim(input))
          end)
        end

        -- navigation.md に準拠したジャンプキーマップ
        -- ]c : 次の変更箇所 (Git Hunk) へジャンプ
        vim.keymap.set("n", "]c", function()
          if vim.wo.diff then
            return "]c"
          end
          vim.schedule(function()
            gs.next_hunk()
          end)
          return "<Ignore>"
        end, { expr = true, buffer = bufnr, desc = "Jump to Next Git Hunk" })

        -- Git操作系 (<leader>g...)
        map("<leader>gp", gs.preview_hunk, "Git Preview Hunk")
        map("<leader>gr", gs.reset_hunk, "Git Reset Hunk")
        map("<leader>gs", gs.stage_hunk, "Git Stage Hunk")
        map("<leader>gu", gs.undo_stage_hunk, "Git Undo Stage Hunk")

        map("<leader>gB", function()
          prompt_base("Gitsigns base (empty = reset to index): ", nil, function(base)
            if base == "" then
              current_base = nil
              gs.reset_base(true)
              vim.notify("Gitsigns base reset to index", vim.log.levels.INFO)
            else
              current_base = base
              gs.change_base(base, true)
              vim.notify("Gitsigns base set to: " .. base, vim.log.levels.INFO)
            end
          end)
        end, "Git Change Base")

        map("<leader>gD", function()
          prompt_base("Diff this against (empty = index): ", current_base or "", function(base)
            if base == "" then
              gs.diffthis()
            else
              gs.diffthis(base)
            end
          end)
        end, "Git Diff This")
      end,
    },
  },
}
