-- media.lua — pemutar musik/video yang sedang aktif (MPRIS).
-- Geser bilah untuk pindah posisi. Klik nama pemutar untuk memilih yang lain, bila ada lebih dari satu.
local y = yazna
local T, U, S = require "tema", require "ui", require "pengaturan"
local m = y.media
local WIDTH, COVER = 350, 92

local function clock(s)
  s = math.max(0, math.floor(s))
  if s >= 3600 then return ("%d:%02d:%02d"):format(s / 3600, s / 60 % 60, s % 60) end
  return ("%d:%02d"):format(s / 60, s % 60)
end
local function current()
  for _, p in ipairs(m.players) do if p.active then return p end end
end
local function name_of(p) local a = y.window_app(p.label); return a and a.name or p.label:sub(1, 1):upper() .. p.label:sub(2) end

local switcher = y.menu(function()
  local r = {}
  for i, p in ipairs(m.players) do r[i] = { name_of(p), function() m.select(p.name) end, check = p.active } end
  return r
end, { side = "top", style = { width = 170, bg = T.surface_container_high, fg = T.on_surface, hover = T.surface_container_highest, border = T.outline_variant, radius = 10 } })

local function side_button(icon, fn)
  return y.row { width = 40, height = 40, radius = 20, justify = "center", bg = "#00000000", hover = { bg = U.tile_hover }, transition = 120,
    on_click = function() fn() end, U.icon(icon, 24) }
end

local function empty()
  return y.column { height = 150, justify = "center", align = "center", gap = 8,
    U.icon("music", 38, T.outline_variant), y.text { text = "Nothing playing", weight = "bold" },
    y.text { text = "Play something and it shows up here", size = 11, fg = T.on_surface_variant } }
end

local function player(pos)
  local icon = function() local p = current(); return p and y.window_app(p.label) and y.window_icon(p.label) end
  local many = function() return #m.players > 1 end
  local seekable = m.seekable and m.length > 0
  local time = { fg = T.on_surface_variant, size = 10 }
  local function label(fn) return y.text { text = fn, size = time.size, fg = time.fg } end
  return y.column { gap = 12,
    y.row { gap = 14,
      y.image { width = COVER, height = COVER, radius = 14, fit = "cover", src = function() return m.art or S.sampul end },
      y.column { grow = 1, gap = 3,
        y.text { text = function() return m.title ~= "" and m.title or "Unknown title" end, size = 15, weight = "bold", max_width = WIDTH - COVER - 42 },
        y.text { text = function() return m.artist end, size = 12, fg = T.on_surface_variant, max_width = WIDTH - COVER - 42,
          visible = function() return m.artist ~= "" end },
        y.box { height = 4 },
        y.row { y.row { height = 26, radius = 13, padding = { 0, 10, 0, 8 }, gap = 6, bg = U.tile, transition = 120,
          hover = { bg = function() return many() and U.tile_hover or U.tile end },
          on_click = function(e) if many() then switcher:toggle(e.node) end end,
          y.stack { width = 16, height = 16, y.row { visible = function() return not icon() end, U.icon("music", 16, T.on_surface_variant) },
            y.row { visible = function() return icon() and true or false end, y.icon(icon, 16) } },
          y.text { text = function() local p = current(); return p and name_of(p) or "" end, size = 11, max_width = 120 },
          y.row { visible = many, U.icon("chevron-down", 16, T.on_surface_variant) } } } } },
    m.length > 0 and y.column { gap = 4,
      seekable and y.slider { value = function() return pos.at / m.length end, knob = 12, thickness = 5, height = 14, bg = y.alpha(T.on_surface, 0.14), fg = T.primary,
          on_change = function(v) pos.at = v * m.length end, on_done = function(v) m.seek(v * m.length) end, on_scroll = function() end }
        or y.bar { height = 5, radius = 2.5, bg = y.alpha(T.on_surface, 0.14), fg = T.primary, value = function() return pos.at / m.length end },
      y.row { label(function() return clock(pos.at) end), y.box { grow = 1 }, label(function() return clock(m.length) end) } },
    y.row { justify = "center", gap = 14, side_button("previous", m.previous),
      y.row { width = 52, height = 52, radius = 26, justify = "center", bg = T.primary, transition = 120, hover = { bg = y.mix(T.primary, T.on_surface, 0.15) },
        on_click = function() m.toggle() end, U.icon(function() return m.playing and "pause" or "play" end, 28, T.on_primary) },
      side_button("next", m.next) } }
end

local panel = U.corner { margin = { 0, 10, 52, 0 }, build = function()
  local pos = y.state { at = 0 }
  local function sync() m.position(function(s) pos.at = s end) end
  y.effect(function() local _ = m.title, m.player, m.playing; sync() end)
  y.every(1, function() if m.playing then sync() end end)
  return U.card { width = WIDTH, padding = 14,
    children = function() return { m.player and player(pos) or empty() } end }
end }
y.on("media", function() panel:toggle() end)
return panel
