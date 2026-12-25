-- osd.lua — volume & kecerahan, lengkap dengan tombol keyboard-nya (tidak perlu keybind di rc.xml).
--   yazna msg volume +5 | -5 | mute        yazna msg brightness +5 | -5
local y = yazna
local T, U = require "tema", require "ui"
local s = y.state { what = "volume" }
local function vol() return s.what == "volume" end
local function level() if vol() then return y.audio.volume end return y.backlight.level or 0 end

local osd = y.overlay { open = false, anchor = "right", margin = { 0, 16, 0, 0 }, click_through = true, build = function()
  return y.column { width = 56, height = 210, radius = 14, bg = T.surface, border = T.outline_variant, padding = { 14, 0 }, gap = 10, align = "center",
    U.icon(function() return not vol() and "brightness-medium" or y.audio.muted and "volume-off" or "volume-high" end, 22),
    y.canvas { width = 10, grow = 1, draw = function(c, w, h)
      c:color(T.surface_container_highest):rrect(0, 0, w, h, 5):fill()
      local v = h * level()
      if v > 1 then c:color(vol() and y.audio.muted and T.outline or T.primary):rrect(0, h - v, w, v, 5):fill() end
    end },
    y.text { text = function() return math.floor(level() * 100 + 0.5) .. "%" end, size = 11 } }
end }

local function step(what, d)
  s.what = what
  local t = what == "volume" and y.audio or y.backlight
  if d == "mute" then y.audio:toggle_mute() else t:change(d / 100) end
  osd:flash(1.5)
end
local function command(what)
  return function(a)
    local d = tonumber((a or ""):match("^([+-]%d+)%%?$")) or a == "mute" and what == "volume" and "mute"
    if not d then return "error: use +5 or -5" end
    step(what, d)
  end
end
y.on("volume", command "volume")
y.on("brightness", command "brightness")

y.bind("XF86AudioRaiseVolume", function() step("volume", 5) end)
y.bind("XF86AudioLowerVolume", function() step("volume", -5) end)
y.bind("XF86AudioMute", function() step("volume", "mute") end)
y.bind("XF86MonBrightnessUp", function() step("brightness", 5) end)
y.bind("XF86MonBrightnessDown", function() step("brightness", -5) end)
y.bind("XF86AudioPlay", function() y.media.toggle() end)
y.bind("XF86AudioNext", function() y.media.next() end)
y.bind("XF86AudioPrev", function() y.media.previous() end)
