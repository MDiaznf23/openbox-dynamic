-- taskbar.lua — daftar window: satu ikon per aplikasi.
--   garis di bawah ikon   satu = satu window, dua/tiga = beberapa window; warna terang = sedang dipakai
--   arahkan pointer       pratinjau semua window-nya (klik = pilih, ✕ atau klik tengah = tutup)
--   klik kiri             satu window: fokus/minimize; beberapa window: tampilkan pratinjau
--   klik tengah           buka window baru
--   klik kanan            menu
--   seret file ke ikon    window-nya muncul ke depan (beberapa window: arahkan ke pratinjaunya)
local y = yazna
local T, U = require "tema", require "ui"
local side = require("tata").top() and "bottom" or "top"        -- kartu dan menu muncul menjauhi bar
local preview = y.window_preview        -- diambil di awal supaya window yang diminimize tetap punya gambar
local W, H = 210, 124                   -- ukuran pratinjau

local function key_of(w) return w.class ~= "" and w.class:lower() or "id" .. w.id end

-- window di workspace ini, dikelompokkan per aplikasi, urut dari yang pertama dibuka
local function groups()
  local list, by = {}, {}
  for _, w in ipairs(y.wm.windows) do
    if w.desktop == y.wm.current or w.desktop == 0 then
      local k = key_of(w)
      local g = by[k]
      if not g then g = { key = k, class = w.class, wins = {}, focused = false, urgent = false }; by[k] = g; list[#list + 1] = g end
      g.wins[#g.wins + 1] = w
      g.focused, g.urgent = g.focused or w.focused, g.urgent or w.urgent
    end
  end
  return list
end
local function windows_of(key)
  for _, g in ipairs(groups()) do if g.key == key then return g.wins end end
  return {}
end

---------------------------------------------------------------- pratinjau
local card

local function close_button(w)
  return y.row { width = 24, height = 24, radius = 6, justify = "center", bg = "#00000000", hover = { bg = T.error_container }, transition = 100,
    on_click = function() y.wm.close(w.id) end, U.icon("close", 15, T.on_surface_variant) }
end
local function pick(w) return function(e)
  if e.button == 2 then y.wm.close(w.id) else card:close(); y.wm.focus(w.id) end
end end

-- Menyeret file dari aplikasi lain: diam sebentar di atas sesuatu = lakukan aksinya.
local dwell
local function hold(sec, fn)
  if dwell then dwell() end
  dwell = fn and y.after(sec, function() dwell = nil; fn() end) or nil
end
local function raise_on_drag(p, w)
  p.on_drag_over = function() hold(0.4, function() card:close(); y.wm.focus(w.id) end) end
  p.on_drag_away = function() hold() end
  return p
end

local function thumb(w)
  local seen = y.window_has_preview(w.id)
  return y.column(raise_on_drag({ padding = { 6, 8, 8, 8 }, gap = 6, radius = 9, transition = 120, on_click = pick(w),
    bg = w.focused and T.surface_container_high or "#00000000", hover = { bg = T.surface_container_highest },
    y.row { gap = 7, width = W, y.icon(y.window_icon(w.class), 16),
      y.text { text = w.title, size = 11, grow = 1 }, close_button(w) },
    y.stack { width = W, height = H, radius = 6, clip = true, bg = T.surface_container_lowest,
      not seen and y.icon(y.window_icon(w.class), 48, { place = "center" }) or preview(w.id, W, H, { place = "center", radius = 4 }) } }, w))
end
local function line(w)                  -- terlalu banyak untuk dijejer: pakai daftar judul
  return y.row(raise_on_drag({ width = 320, height = 34, padding = { 0, 5, 0, 10 }, gap = 9, radius = 7, on_click = pick(w),
    bg = w.focused and T.surface_container_high or "#00000000", hover = { bg = T.surface_container_highest },
    y.icon(y.window_icon(w.class), 18), y.text { text = w.title, size = 12, grow = 1 }, close_button(w) }, w))
end

card = y.hover_card { delay = 400, side = side, gap = 12, build = function(key)
  local fit = #windows_of(key) * (W + 20) < y.monitors()[1].width - 40
  return y.stack { radius = 14, clip = true, U.sheet(14),
    y.box { dir = fit and "row" or "column", padding = 6, gap = 2, children = function()
      local r = {}
      for i, w in ipairs(windows_of(key)) do r[i] = (fit and thumb or line)(w) end
      if #r == 0 then y.after(0, function() card:close() end) end      -- window terakhirnya ditutup
      return r
    end } }
end }

---------------------------------------------------------------- tombol
local target
local menu = y.menu(function()
  local wins, app = windows_of(target.key), y.window_app(target.class)
  local r = {}
  if app then r[1] = { app.name, function() y.launch(app) end, icon = y.window_icon(target.class) }; r[2] = "-" end
  r[#r + 1] = { #wins > 1 and "Close all windows" or "Close window", function() for _, w in ipairs(wins) do y.wm.close(w.id) end end, svg = "close" }
  return r
end, { side = side, margin = 12, style = { width = 200, bg = T.surface_container_low, fg = T.on_surface, hover = T.surface_container_highest, border = T.outline_variant, radius = 8 } })

-- polos = tanpa kotak di belakang aplikasi yang aktif; garis di bawahnya sudah cukup
local function button(g, polos)
  local function click(e)
    if e.button == 3 then target = { key = g.key, class = g.class }; card:close(); menu:open(e.node); return end
    if e.button == 2 then local app = y.window_app(g.class); if app then y.launch(app) end return end
    local wins = g.wins
    if #wins == 1 then
      card:close()
      if wins[1].focused then y.wm.minimize(wins[1].id) else y.wm.focus(wins[1].id) end
    elseif card.node == e.node then card:close()
    else card:show(e.node, g.key) end
  end
  return y.stack { width = 38, height = 34, radius = polos and 12 or 7, transition = 150, on_click = click,
    on_enter = function(e) card:enter(e.node, g.key) end, on_leave = function() card:leave() end,
    on_drag_over = function(e)
      hold(0.45, function() if #g.wins == 1 then y.wm.focus(g.wins[1].id) else card:show(e.node, g.key) end end)
    end,
    on_drag_away = function() hold(); card:leave() end,
    bg = function() return g.urgent and T.error_container or g.focused and not polos and y.alpha(T.pick(T.primary_container, T.primary), 0.75) or "#00000000" end,
    hover = { bg = function() return g.focused and not polos and T.pick(T.primary_container, T.primary) or y.alpha(T.on_surface, 0.12) end },
    y.column { padding = { 3, 0, 0, 0 }, align = "center", place = "top", y.icon(function() return y.window_icon(g.class) end, 24) },
    y.row { place = "bottom", gap = 3, padding = { 0, 0, 2, 0 }, children = function()
      local r, n = {}, math.min(3, #g.wins)
      local color = g.focused and (polos and T.primary or T.pick(T.primary, T.on_primary)) or T.outline
      for i = 1, n do r[i] = y.box { height = 3, radius = 1.5, bg = color, width = n > 1 and 7 or g.focused and 16 or 7 } end
      return r
    end } }
end

return function(polos)
  return y.row { gap = polos and 2 or 4, each = { key = "key", items = groups, build = function(g) return button(g, polos) end } }
end
