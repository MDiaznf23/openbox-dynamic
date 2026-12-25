-- bar.lua — bar bawah: menu, workspace, daftar window, tray, status, jam.
local y = yazna
local T, U, N = require "tema", require "ui", require "jaringan"
local taskbar = require "taskbar"
local P = {
  menu = require "panel.menu", notif = require "panel.notifikasi", media = require "panel.media",
  kontrol = require "panel.kontrol", kalender = require "panel.kalender",
}

local pill = T.pick(T.on_primary, T.secondary_fixed_dim)
local pill_hover = T.pick(T.on_secondary, T.outline)

local function module(open, ...)
  return y.row { height = 28, radius = 14, padding = { 0, 14 }, gap = 11, bg = pill, hover = { bg = pill_hover }, transition = 120,
    on_click = open, ... }
end

local function volume_icon()
  local v = y.audio.volume
  return y.audio.muted and "volume-off" or v <= 0.3 and "volume-low" or v <= 0.7 and "volume-medium" or "volume-high"
end
local function bright_icon()
  local v = y.backlight.level or 1
  return v <= 0.33 and "brightness-low" or v <= 0.66 and "brightness-medium" or "brightness-high"
end
local function battery_icon()
  local b = y.sys.battery or 0
  if y.sys.charging then return "battery-charging" end
  return b <= 10 and "battery-alert" or b >= 95 and "battery-full" or "battery-" .. math.floor(b / 100 * 7)
end

local function workspaces()
  return y.row { height = 28, radius = 14, bg = T.pick(T.surface_container_high, T.secondary_fixed_dim), 
    bg2 = T.pick(T.on_secondary_fixed, T.secondary_fixed_dim),
    on_scroll = function(e) y.goto_desktop((y.wm.current - 1 - e.dir) % #y.wm.desktops + 1) end,
    each = { key = "index", items = function() return y.wm.desktops end, build = function(d)
      return y.row { width = 38, height = 28, radius = 14, justify = "center", transition = 150,
        bg = function()
          return d.urgent and T.error_container or d.current and T.pick(T.primary_container, y.alpha(T.tertiary, 0.4)) or "#00000000"
        end,
        hover = { bg = function() return T.pick(T.on_secondary, T.outline) end },
        on_click = function() y.goto_desktop(d.index) end,
        y.text { text = function() return d.index end, size = 12, fg = function() return d.current and T.on_surface or T.on_surface_variant end } }
    end } }
end

local stops = T.dark
  and { T.on_secondary_fixed, T.surface_dim, T.on_primary_fixed, T.surface_container, T.on_primary, T.surface_container_low, T.on_secondary }
  or { T.secondary_fixed, T.surface_dim, T.primary_fixed_dim, T.surface_container, T.primary_fixed, T.surface_container, T.secondary_fixed_dim }

y.panel { edge = "bottom", height = 42, dir = "stack",
  U.gradient(135, stops),
  y.box { place = "top", height = 2, width = y.monitors()[1].width, bg = T.outline_variant },
  y.row { place = "left", gap = 12, padding = { 2, 8, 0, 8 },
    y.row { padding = { 4, 10 }, radius = 8, bg = "#00000000", hover = { bg = y.alpha(T.on_surface, 0.12) }, transition = 120,
      on_click = function() P.menu:toggle() end, U.icon("arch", 20) },
    workspaces(), taskbar() },
  y.row { place = "right", gap = 6, padding = { 2, 8, 0, 8 },
    y.row { padding = { 0, 6 }, visible = function() return y.wm.tray > 0 end, y.tray { size = 17, gap = 9 } },
    module(function() P.notif:toggle() end,
      U.icon(function() local n = y.notifications; return n.dnd and "bell-off" or #n.history + #n.popups > 0 and "bell" or "bell-empty" end)),
    module(function() P.media:toggle() end, U.icon(function() return y.media.playing and "music-playing" or "music" end)),
    module(function() P.kontrol:toggle() end,
      U.icon(N.wifi_icon), U.icon(bright_icon), U.icon(volume_icon),
      y.row { gap = 5, visible = function() return y.sys.battery ~= nil end, U.icon(battery_icon),
        y.text { size = 11, text = function() return (y.sys.battery or 0) .. "%" end } }),
    y.column { padding = { 0, 6 }, align = "center", on_click = function() P.kalender:toggle() end,
      y.text { text = y.clock("%H:%M"), size = 12, weight = "bold" },
      y.text { text = y.clock("%a, %d %b"), size = 12, weight = "bold" } } },
}
