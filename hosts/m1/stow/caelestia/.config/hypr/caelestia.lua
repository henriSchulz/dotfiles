-- Caelestia shell instead of the Omarchy shell.
--
-- hyprland.lua loads this twice-over: dofile() before Omarchy's defaults installs the
-- launcher swap, and the returned function rebinds the shell keys after all other binds.
-- To go back to the Omarchy shell, remove those two lines from hyprland.lua.

local launcher = os.getenv("HOME") .. "/.local/bin/caelestia-launch"

-- Omarchy starts its shell from the session autostart and from omarchy-restart-shell
-- (which goes through hl.dsp.exec_cmd). Redirect both.
local function swap(fn)
  return function(cmd, ...)
    if cmd == "omarchy-launch-shell" then cmd = launcher end
    return fn(cmd, ...)
  end
end
hl.exec_cmd = swap(hl.exec_cmd)
hl.dsp.exec_cmd = swap(hl.dsp.exec_cmd)

return function()
  local function rebind(keys, description, name, options)
    hl.unbind(keys)
    o.bind(keys, description, hl.dsp.global("caelestia:" .. name), options)
  end

  rebind("SUPER + SPACE", "Launcher", "launcher")
  rebind("SUPER + ALT + SPACE", "Dashboard", "dashboard")
  rebind("SUPER + ESCAPE", "Session menu", "session")
  rebind("XF86PowerOff", "Power menu", "session", { locked = true })
  rebind("SUPER + CTRL + L", "Lock system", "lock")
  rebind("SUPER + comma", "Clear notifications", "clearNotifs")
  rebind("SUPER + SHIFT + comma", "Clear notifications", "clearNotifs")
  rebind("XF86AudioNext", "Next track", "mediaNext", { locked = true })
  rebind("XF86AudioPrev", "Previous track", "mediaPrev", { locked = true })
  rebind("XF86AudioPlay", "Play/pause", "mediaToggle", { locked = true })
  rebind("XF86AudioPause", "Play/pause", "mediaToggle", { locked = true })
end
