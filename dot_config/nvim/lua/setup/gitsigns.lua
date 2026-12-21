local git = require("custom_api.git")
local github = require("custom_api.github")
local try = require("custom_api.try")
local util = require("custom_api.util")

local log_info = vim.log.levels.INFO

return function()
  local gitsigns = require("gitsigns")

  local opts = {
    signs = {
      add = { text = "▎" },
      change = { text = "▎" },
      delete = { text = "" },
      topdelete = { text = "" },
      changedelete = { text = "▎" },
      untracked = { text = "▎" },
    },
    signs_staged = {
      add = { text = "▎" },
      change = { text = "▎" },
      delete = { text = "" },
      topdelete = { text = "" },
      changedelete = { text = "▎" },
    },
    signs_staged_enable = true,
    signcolumn = true,
    numhl = true,
    current_line_blame = true,
    on_attach = function(bufnr)
      map({
        mode = "n",
        lhs = "]g",
        rhs = function()
          if vim.wo.diff then
            vim.cmd.normal({ "]c", bang = true })
          else
            ---@diagnostic disable-next-line: param-type-mismatch
            gitsigns.nav_hunk("next", { target = "all" })
          end
        end,
        desc = "Gitsigns: go to next hunk",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "[g",
        rhs = function()
          if vim.wo.diff then
            vim.cmd.normal({ "[c", bang = true })
          else
            ---@diagnostic disable-next-line: param-type-mismatch
            gitsigns.nav_hunk("prev", { target = "all" })
          end
        end,
        desc = "Gitsigns: go to previous hunk",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>ga",
        rhs = gitsigns.stage_hunk,
        desc = "Gitsigns: Stage Hunk",
        buffer = bufnr,
      })

      map({
        mode = "v",
        lhs = "<leader>ga",
        rhs = function()
          gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
        end,
        desc = "Gitsigns: Stage Hunk",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gA",
        rhs = gitsigns.stage_buffer,
        desc = "Gitsigns: Stage Entire Buffer",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gr",
        rhs = gitsigns.reset_hunk,
        desc = "Gitsigns: Reset Hunk",
        buffer = bufnr,
      })

      map({
        mode = "v",
        lhs = "<leader>gr",
        rhs = function()
          gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
        end,
        desc = "Gitsigns: Reset Hunk",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gR",
        rhs = gitsigns.reset_buffer,
        desc = "Gitsigns: Reset Buffer",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gU",
        rhs = gitsigns.reset_buffer_index,
        desc = "Gitsigns: Unstage Buffer (git reset)",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gp",
        rhs = gitsigns.preview_hunk,
        desc = "Gitsigns: Preview Hunk",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gi",
        rhs = gitsigns.preview_hunk_inline,
        desc = "Gitsigns: Preview Hunk (inline)",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gB",
        rhs = function()
          gitsigns.blame_line({ full = true })
        end,
        desc = "Gitsigns: blame line (full)",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gc",
        rhs = function()
          gitsigns.show_commit()
        end,
        desc = "Gitsigns: Show Commit",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gq",
        rhs = gitsigns.setqflist,
        desc = "Gitsigns: Hunks to Quickfix (buffer)",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>gQ",
        rhs = function()
          gitsigns.setqflist("all")
        end,
        desc = "Gitsigns: Hunks to Quickfix (all files)",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<C-g>dhd",
        rhs = function()
          ---@diagnostic disable-next-line: param-type-mismatch
          gitsigns.diffthis("~1", { vertical = true })
        end,
        desc = "Gitsigns: side-by-side",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<C-g>did",
        rhs = function()
          gitsigns.diffthis(nil, { vertical = true })
        end,
        desc = "Gitsigns: side-by-side",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<C-g>dis",
        rhs = gitsigns.show,
        desc = "Gitsigns: show index version",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<C-g>dw",
        rhs = gitsigns.toggle_word_diff,
        desc = "Gitsigns: toggle word diff",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<C-g>dl",
        rhs = gitsigns.toggle_linehl,
        desc = "Gitsigns: toggle line highlight",
        buffer = bufnr,
      })

      -- Buffer-local, so blame keys exist only where gitsigns attached.
      local function blame_sha_at_cursor()
        return try(function()
          return git.blame_sha({ file = vim.api.nvim_buf_get_name(bufnr), line = vim.fn.line(".") })
        end, { label = "git.blame_sha" })
      end

      local function commit_url_at_cursor()
        local sha = blame_sha_at_cursor()
        if not sha then
          return
        end

        return try(function()
          return github.commit_url(sha)
        end, { label = "github.commit_url" })
      end

      map({
        mode = "n",
        lhs = "<C-g>Bt",
        rhs = gitsigns.toggle_current_line_blame,
        desc = "Gitsigns: toggle current line blame",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<C-g>By",
        rhs = function()
          local sha = blame_sha_at_cursor()
          if not sha then
            return
          end

          util.copy_to_system_clipboard(sha)
          vim.notify(("Copied commit SHA to clipboard: `%s`"):format(sha), log_info, { title = "Git Blame" })
        end,
        desc = "Git Blame: copy commit SHA",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<C-g>Bo",
        rhs = function()
          local url = commit_url_at_cursor()
          if not url then
            return
          end

          vim.ui.open(url)
        end,
        desc = "Git Blame: open commit URL",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<C-g>BO",
        rhs = function()
          local url = commit_url_at_cursor()
          if not url then
            return
          end

          util.copy_to_system_clipboard(url)
          vim.notify(("Copied commit URL to clipboard: `%s`"):format(url), log_info, { title = "Git Blame" })
        end,
        desc = "Git Blame: copy commit URL",
        buffer = bufnr,
      })

      map({
        mode = { "o", "x" },
        lhs = "ih",
        rhs = gitsigns.select_hunk,
        desc = "Gitsigns: Change in Hunk (text object)",
        buffer = bufnr,
      })
    end,
  }

  require("gitsigns").setup(opts)

  -- Global, unlike the buffer-local `<leader>gB`.
  map({
    mode = "n",
    lhs = "<leader>gm",
    rhs = function()
      gitsigns.blame_line({ full = true })
    end,
    desc = "Gitsigns: blame line (full, global alias)",
  })

  -- A revision and a path can both hold colons, as the index revision `:0` does. So the match
  -- skips one optional leading colon, then a revision without colons, then one colon.
  local function path_after_revision(text)
    return text:match("^:?[^:]+:(.*)")
  end

  -- gitsigns opens the split before naming the blame buffer, so a second blame of the same file fails with E95.
  -- The blame name is `gitsigns-blame://<gitdir>//<rev>:<path>`.
  -- Its gitdir and whole path must match, and any revision counts.
  -- Every window is searched, because buffer names are global across tabs.
  -- Fugitive revision buffers and bare repositories lack a working-tree path, so `FugitiveParse` supplies it.
  local function relative_path_for_current_buffer(root)
    local file = vim.api.nvim_buf_get_name(0)

    if vim.startswith(file, "fugitive://") then
      return path_after_revision(vim.fn.FugitiveParse(file)[1])
    end

    -- A root of `/` already ends in the separator.
    local prefix = (root:gsub("/+$", "")) .. "/"
    if vim.startswith(file, prefix) then
      return file:sub(#prefix + 1)
    end
  end

  local function blame_window_for_current_buffer()
    local status = vim.b.gitsigns_status_dict
    if not (status and status.gitdir and status.root) then
      return
    end

    local relative_path = relative_path_for_current_buffer(status.root)
    if not relative_path then
      return
    end

    local prefix = ("gitsigns-blame://%s//"):format(status.gitdir)

    for _, window in ipairs(vim.api.nvim_list_wins()) do
      local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(window))
      if vim.startswith(name, prefix) and path_after_revision(name:sub(#prefix + 1)) == relative_path then
        return window
      end
    end
  end

  -- In the blame split, `R` reblames at the parent of the commit under the cursor, which walks a line's history.
  map({
    mode = "n",
    lhs = "<leader>gM",
    rhs = function()
      local blame_window = blame_window_for_current_buffer()
      if blame_window then
        vim.api.nvim_set_current_win(blame_window)
        return
      end

      gitsigns.blame()
    end,
    desc = "Gitsigns: blame file (walk commits)",
  })
end
