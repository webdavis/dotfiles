-- Maps a Snacks toggle to its keys, and shows its state on that key's row in keytools' menu.
return function(toggle, keys)
  toggle:map(keys)
  require("pantry.keytools").toggle(keys, function()
    return toggle:get()
  end)
end
