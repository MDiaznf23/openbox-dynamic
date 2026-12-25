-- ui.lua — potongan yang dipakai semua panel.
local y = yazna
local T = require "tema"
local U = {}

-- kutip untuk shell. Pakai ini untuk apa pun yang bukan tulisanmu sendiri (SSID, nama file, ...)
function U.q(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end

-- linear-gradient CSS: sudut dalam derajat, warna berjarak rata, sudut membulat, garis tepi
function U.gradient(deg, stops, radius, border)
  return y.canvas { draw = function(c, w, h)
    local a = math.rad(deg)
    local dx, dy = math.sin(a), -math.cos(a)
    local half = (math.abs(w * dx) + math.abs(h * dy)) / 2
    c:linear(w / 2 - dx * half, h / 2 - dy * half, w / 2 + dx * half, h / 2 + dy * half, unpack(stops))
    c:rrect(0, 0, w, h, radius or 0):fill()
    if border then c:color(border):line_width(1.5):rrect(0.75, 0.75, w - 1.5, h - 1.5, (radius or 0) - 0.75):stroke() end
  end }
end

-- Latar semua panel: netral di tengah supaya teks mudah dibaca, dengan rona wallpaper di dua pojoknya
-- (warna yang sama dengan gradasi bar). Mau polos? Ganti SHEET menjadi { T.surface_container_lowest, T.surface_container_lowest }.
local BASE = T.surface_container_lowest
local SHEET = T.dark and { T.on_primary, y.mix(T.on_primary_fixed, BASE, 0.6), BASE, T.on_primary_fixed }
  or { T.primary_fixed, T.surface, T.surface, T.secondary_fixed }
U.SHEET = SHEET
function U.sheet(radius) return U.gradient(140, SHEET, radius or 18, T.outline_variant) end

-- warna kartu di atas latar itu: tembus pandang, jadi ronanya tetap terasa
U.tile, U.tile_hover = y.alpha(T.on_surface, 0.07), y.alpha(T.on_surface, 0.13)
U.active = T.pick(T.primary_container, y.alpha(T.primary, 0.22))

-- kotak panel. Isinya sama seperti y.column (atau dir = "row")
function U.card(p)
  local width, height, radius = p.width, p.height, p.radius or 18
  p.width, p.height, p.radius = nil, nil, nil
  return y.stack { radius = radius, clip = true, width = width, height = height, U.sheet(radius), y.column(p) }
end

-- judul panel: teks besar, keterangan kecil di bawahnya, lalu tombol-tombol di kanan. left = tombol di kiri (opsional)
function U.header(title, note, left, ...)
  return y.row { height = 40, padding = { 0, 0, 0, left and 0 or 4 }, gap = 8, left,
    y.column { grow = 1, y.text { text = title, size = 18, weight = "bold" },
      note and y.text { text = note, size = 10, fg = T.on_surface_variant, max_width = 190 } }, ... }
end
function U.round(icon, fn, tip, on)
  return y.row { width = 36, height = 36, radius = 18, justify = "center", transition = 140, tooltip = tip, on_click = fn,
    bg = function() return on and on() and U.active or U.tile end, hover = { bg = U.tile_hover }, U.icon(icon, 18) }
end

-- ikon SVG dari folder icons/, diwarnai fg. name boleh fungsi, misalnya untuk ikon volume.
-- Mau ganti gambarnya? Timpa icons/<nama>.svg. Mau ikon berwarna asli? y.svg(name, size, { tint = false })
function U.icon(name, size, fg) return y.svg(name, size or 18, { fg = fg or T.on_surface }) end

function U.line() return y.box { height = 1, bg = T.outline_variant } end

function U.title(s) return y.text { text = s, size = 14, weight = "bold", grow = 1 } end

function U.icon_button(name, size, fn, tip)
  return y.row { padding = { 4, 8 }, radius = 8, bg = "#00000000", hover = { bg = T.surface_container_high }, transition = 120,
    justify = "center", tooltip = tip, on_click = fn, U.icon(name, size, T.on_surface_variant) }
end

function U.switch(on, fn)
  return y.stack { width = 40, height = 22, radius = 11, transition = 160, on_click = fn,
    bg = function() return on() and T.primary or T.surface_container_highest end,
    y.box { width = 16, height = 16, radius = 8, y = 3, transition = 160, bg = function() return on() and T.on_primary or T.on_surface_variant end,
      x = function() return on() and 21 or 3 end } }
end

-- popup di pojok kanan bawah, tepat di atas bar
function U.corner(p)
  p.anchor, p.margin = "bottom-right", p.margin or { 0, 10, 52, 0 }
  return y.popup(p)
end

function U.notify(title, body) y.exec("notify-send " .. U.q(title) .. " " .. U.q(body or "")) end

return U
