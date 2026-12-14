-- Only in `yaml.ansible` buffers, as before.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "yaml.ansible",
  callback = function(event)
    vim.keymap.set("n", "<leader>ar", function()
      require("ansible").run()
    end, { desc = "Ansible: Run Playbook／Role", silent = true, buffer = event.buf })
  end,
})
