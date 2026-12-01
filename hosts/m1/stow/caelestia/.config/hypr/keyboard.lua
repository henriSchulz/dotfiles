-- German layout, Caps Lock stays Caps Lock (with its LED): Omarchy's default turns it into Compose.
hl.config({ input = { kb_layout = "de", kb_options = "" } })

-- Keyboard backlight: on while typing, off after 30 s idle. Replaces henri.kbdlight-v3,
-- which only runs inside the Omarchy shell.
local level = 6 -- of 255 (the level last set in the old Control Center)
local timeout = 30
local last, lit = os.time(), false

local function led(value)
  hl.dispatch(hl.dsp.exec_cmd("brightnessctl -q -d kbd_backlight set " .. value))
end

local function watch()
  hl.timer(function()
    if os.time() - last >= timeout then
      lit = false
      led(0)
    else
      watch()
    end
  end, { timeout = 1000, type = "oneshot" })
end

local function wake()
  last = os.time()
  if lit then return end
  lit = true
  led(level)
  watch()
end

hl.on("input.keyboard.key", function(_, _, state)
  if state == 1 then wake() end
end)
wake()
