-- bar.lua — bar: menu, workspace, daftar window, tray, status, jam.
-- Gaya (Islands, Full, Floating, Classic), letak, dan urutan modulnya diatur dari Settings > Bar; lihat tata.lua.
local y = yazna
local T, U, N, B = require "tema", require "ui", require "jaringan", require "tata"
local taskbar = require "taskbar"
local P = {
  menu = require "panel.menu", notif = require "panel.notifikasi", media = require "panel.media",
  kontrol = require "panel.kontrol", kalender = require "panel.kalender",
}

local pill = T.pick(T.on_primary, T.secondary_fixed_dim)
local pill_hover = T.pick(T.on_secondary, T.outline)

local function pill_module(open, ...)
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

local function numbers()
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

-- titik: penuh = ada window, kosong = tidak ada; yang aktif melebar dan menampilkan nomornya
local function dots()
  return y.row { height = 28, gap = 2, on_scroll = function(e) y.goto_desktop((y.wm.current - 1 - e.dir) % #y.wm.desktops + 1) end,
    each = { key = "index", items = function() return y.wm.desktops end, build = function(d)
      return y.stack { height = 22, radius = 11, transition = 160, width = function() return d.current and 32 or 20 end,
        bg = function() return d.urgent and T.error_container or d.current and T.primary or "#00000000" end,
        hover = { bg = function() return d.current and T.primary or y.alpha(T.on_surface, 0.14) end },
        on_click = function() y.goto_desktop(d.index) end,
        y.text { place = "center", text = function() return d.index end, size = 12, weight = "bold", fg = T.on_primary, visible = function() return d.current end },
        y.box { place = "center", width = 8, height = 8, radius = 4, border_width = 1.5, visible = function() return not d.current end,
          border = function() return d.windows > 0 and T.on_surface_variant or T.outline end,
          bg = function() return d.windows > 0 and T.on_surface_variant or "#00000000" end } }
    end } }
end

---------------------------------------------------------------- modul
-- live = false untuk bar kecil di pratinjau Settings (tray hanya boleh ada satu)
local mod = {}
local function classic() return B.style().id == "classic" end
local function flat(open, ...)                    -- tanpa kapsul; wadahnya sudah ada
  return y.row { height = 28, radius = 14, padding = { 0, 8 }, gap = 9, bg = "#00000000", hover = { bg = y.alpha(T.on_surface, 0.12) }, transition = 120,
    on_click = open, ... }
end
local function module(...) return (classic() and pill_module or flat)(...) end
local function battery()
  return y.row { gap = classic() and 5 or 3, visible = function() return y.sys.battery ~= nil end, U.icon(battery_icon, classic() and 18 or 17),
    y.text { size = classic() and 11 or 12, text = function() return (y.sys.battery or 0) .. "%" end } }
end

function mod.menu()
  return y.row { padding = classic() and { 4, 10 } or { 4, 6 }, radius = 8, bg = "#00000000", hover = { bg = y.alpha(T.on_surface, 0.12) }, transition = 120,
    on_click = function() P.menu:toggle() end, U.icon("arch", classic() and 20 or 18) }
end
function mod.workspaces() return (B.spaces() == "dots" and dots or numbers)() end
function mod.apps() return taskbar(not classic()) end
function mod.tray(live)
  if not live then return nil end
  return y.row { padding = { 0, 6 }, visible = function() return y.wm.tray > 0 end, y.tray { size = 17, gap = 9 } }
end
function mod.notifications()
  return module(function() P.notif:toggle() end,
    U.icon(function() local n = y.notifications; return n.dnd and "bell-off" or #n.history + #n.popups > 0 and "bell" or "bell-empty" end, classic() and 18 or 17))
end
function mod.media()
  local m = y.media
  local icon = function() return m.playing and "music-playing" or "music" end
  if classic() then return module(function() P.media:toggle() end, U.icon(icon)) end
  return module(function() P.media:toggle() end, U.icon(icon, 16, function() return m.playing and T.primary or T.on_surface end),
    y.text { size = 12, fg = T.primary, max_width = 120, text = function() return m.artist or "" end,
      visible = function() return m.playing and (m.artist or "") ~= "" end })
end
function mod.status()
  if classic() then return module(function() P.kontrol:toggle() end, U.icon(N.wifi_icon), U.icon(bright_icon), U.icon(volume_icon), battery()) end
  return module(function() P.kontrol:toggle() end, U.icon(N.wifi_icon, 17), U.icon(volume_icon, 17), battery())
end
function mod.clock()
  if classic() then
    return y.column { padding = { 0, 6 }, align = "center", on_click = function() P.kalender:toggle() end,
      y.text { text = y.clock("%H:%M"), size = 12, weight = "bold" },
      y.text { text = y.clock("%a, %d %b"), size = 12, weight = "bold" } }
  end
  return flat(function() P.kalender:toggle() end, y.text { text = y.clock("%a %d %b"), size = 12, fg = T.on_surface_variant },
    y.box { width = 1, height = 14, bg = y.alpha(T.on_surface, 0.25) },
    y.text { text = y.clock("%H:%M"), size = 12, weight = "bold" })
end

---------------------------------------------------------------- wadah
local stops = T.dark
  and { T.on_secondary_fixed, T.surface_dim, T.on_primary_fixed, T.surface_container, T.on_primary, T.surface_container_low, T.on_secondary }
  or { T.secondary_fixed, T.surface_dim, T.primary_fixed_dim, T.surface_container, T.primary_fixed, T.surface_container, T.secondary_fixed_dim }
-- sama dengan panel: netral, dengan rona wallpaper di ujungnya
local base = T.pick(T.surface_container_lowest, T.surface)
local tint = T.pick(y.mix(T.on_primary, T.surface_container_lowest, 0.45), T.primary_fixed)

-- isi satu zona, dibuat ulang saat susunannya diubah
local function zone(name, live, gap)
  return y.row { gap = gap, children = function()
    local r = {}
    for _, id in ipairs(B.layout()[name]) do r[#r + 1] = mod[id](live) end
    return r
  end }
end
-- pulau kosong tidak ditampilkan: tanpa modul, atau isinya hanya daftar window yang sedang kosong
local function filled(name, live)
  for _, id in ipairs(B.layout()[name]) do
    if id == "tray" then if live and y.wm.tray > 0 then return true end
    elseif id == "apps" then
      for _, w in ipairs(y.wm.windows) do if w.desktop == y.wm.current or w.desktop == 0 then return true end end
    else return true end
  end
  return false
end
local function island(name, live)
  local fill = name == "center" and { base, base } or { tint, base, base }
  return y.stack { place = name, height = 36, radius = 18, clip = true, visible = function() return filled(name, live) end,
    U.gradient(name == "right" and 240 or 120, fill, 18, T.outline_variant), y.row { height = 36, padding = { 0, 8 }, zone(name, live, 4) } }
end

local function view(width, live)
  local st, top = B.style(), B.top()
  local p = { width = width, height = st.height, dir = "stack" }
  if st.id == "islands" then
    p[1] = y.stack { place = "center", width = width - 16, height = 36, island("left", live), island("center", live), island("right", live) }
  elseif st.id == "floating" then
    p[1] = y.stack { place = "center", width = width - 16, height = 38, radius = 19, clip = true,
      U.gradient(90, { tint, base, base, base, tint }, 19, T.outline_variant),
      y.row { place = "left", padding = { 0, 10 }, zone("left", live, 4) }, y.row { place = "center", zone("center", live, 4) },
      y.row { place = "right", padding = { 0, 10 }, zone("right", live, 4) } }
  else
    local full = st.id == "full"
    local line = full and 1 or 2
    local pad = full and { top and 0 or 1, 10, top and 1 or 0, 10 } or { top and 0 or 2, 8, top and 2 or 0, 8 }
    p[1] = full and U.gradient(90, { tint, base, base, base, tint }) or U.gradient(135, stops)
    p[2] = y.box { place = top and "bottom" or "top", height = line, width = width, bg = T.outline_variant }
    for _, z in ipairs { "left", "center", "right" } do
      p[#p + 1] = y.row { place = z, padding = pad, zone(z, live, full and 4 or z == "left" and 12 or 6) }
    end
  end
  return p
end

local p = view(y.monitors()[1].width, true)
p.edge, p.width = B.top() and "top" or "bottom", nil
y.panel(p)

-- bar yang sama, untuk pratinjau di Settings
return { preview = function(width) return y.stack(view(width, false)) end }
