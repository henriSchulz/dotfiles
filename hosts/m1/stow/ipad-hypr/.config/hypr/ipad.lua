-- The iPad as screen and touchscreen (ipad-link + ipadcast) on the stock Omarchy Hyprland config:
-- only the parts ipadcast needs. It writes the flag files in $XDG_RUNTIME_DIR/ipadcast and reloads.
local dir = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/ipadcast/"
local function lines(name)
  local out, f = {}, io.open(dir .. name, "r")
  if not f then return nil end
  for line in f:lines() do out[#out + 1] = line end
  f:close()
  return out
end

-- A real monitor sits at 0x0; the virtual screen far away, out of the pointer's reach.
hl.monitor({ output = "DP-1", mode = "preferred", position = "0x0", scale = 1 })
hl.monitor({ output = "HEADLESS-SPARE", mode = "1770x1230@60", position = "20000x20000", scale = 1.5 })
hl.workspace_rule({ workspace = "name:spare", monitor = "HEADLESS-SPARE", default = true, persistent = true })

-- The shape ipadcast gave the virtual screen for the viewing device ("MODE POSITION SCALE TRANSFORM").
local shape = lines("spare-shape")
if shape then
  local mode, pos, scale, tr = (shape[1] or ""):match("^(%S+) (%S+) (%S+) (%d)$")
  if mode then
    hl.monitor({ output = "HEADLESS-SPARE", mode = mode, position = pos, scale = tonumber(scale), transform = tonumber(tr) })
  end
end

-- While the iPad casts, a real monitor only mirrors its screen.
for _, name in ipairs(lines("mirror-monitor") or {}) do
  if name ~= "" then
    hl.monitor({ output = name, mode = "preferred", position = "0x0", scale = 1, mirror = "HEADLESS-SPARE" })
  end
end

-- Fingers and pencil cover the output the iPad shows.
local touch = lines("touch-output")
if touch and touch[1] and touch[1] ~= "" then
  hl.config({ input = { touchdevice = { output = touch[1] }, tablet = { output = touch[1] } } })
end

if lines("cursor-hidden") then hl.config({ cursor = { invisible = true } }) end
if lines("no-blur") then hl.config({ decoration = { blur = { enabled = false } } }) end

-- "Mac Input" off (dashboard, iPad tab): the Mac's own keyboard and trackpad are off.
if lines("mac-input-off") then
  hl.device({ name = "apple-spi-keyboard", enabled = false })
  hl.device({ name = "apple-spi-trackpad", enabled = false })
end

-- Keeps HEADLESS-SPARE around, so there is always a screen to give the iPad.
o.launch_on_start("hypr-spare-output")
