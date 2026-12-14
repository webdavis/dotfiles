-- `!done` leaves out completed tasks, because `due:today` matches them too.

return function()
  require("damnit").setup({
    views = {
      today = "!done & (due:today | overdue)",
      upcoming = "!done & (due:this-week | due:next-week)",
      -- dam stores the Todoist project webdavis > dotfiles under this path.
      dotfiles = "!done & path:webdavis/dotfiles/",
    },
  })
end
