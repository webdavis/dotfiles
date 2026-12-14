local toggle_key = require("custom_api.toggle_key")

return function()
  local markview = require("markview")

  require("markview.extras.editor").setup()

  local snacks = require("snacks")

  local markview_global_toggle = snacks.toggle({
    name = "Markview (global)",
    get = function()
      local state = require("markview.state")
      local attached = state.get_attached_buffers()
      if #attached == 0 then
        return state.get_buffer_state(-1, true).enable
      else
        return state.get_buffer_state(attached[1], false).enable
      end
    end,
    set = function(state)
      if state then
        markview.commands.Enable()
      else
        markview.commands.Disable()
      end
    end,
  })
  toggle_key(markview_global_toggle, "<leader>uu")

  local markview_buffer_toggle = snacks.toggle({
    name = "Markview (buffer)",
    get = function()
      local bufnr = vim.api.nvim_get_current_buf()
      local buf_state = require("markview.state").vars.buffer_states[bufnr]
      return buf_state and buf_state.enable == true
    end,
    set = function(state)
      if state then
        markview.commands.enable()
      else
        markview.commands.disable()
      end
    end,
  })
  toggle_key(markview_buffer_toggle, "<leader>uU")
end
