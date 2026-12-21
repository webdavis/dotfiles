return function(args, callback)
  return hs.task.new("/opt/homebrew/bin/gtimeout", function(code, output, err)
    if code == 124 or code == 137 then
      err = "AeroSpace didn’t respond within 3 seconds"
    end
    callback(code, output, err)
  end, { "--kill-after=1", "3", "/opt/homebrew/bin/aerospace", table.unpack(args) })
end
