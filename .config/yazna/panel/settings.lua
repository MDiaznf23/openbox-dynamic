-- settings.lua — jendela pengaturan: warna (mesin, varian, mode) bar (gaya, susunan, letak), pintasan keyboard, dan pembaruan.   yazna msg settings
-- Pilihan warna disimpan di config mesinnya sendiri (m3-colors.conf / warnaza.conf), lalu langsung diterapkan.
local y = yazna
local T, U, B = require "tema", require "ui", require "tata"
local HOME = os.getenv("HOME")
local CONF = { m3wal = HOME .. "/.config/m3-colors/m3-colors.conf", warnaza = HOME .. "/.config/warnaza/warnaza.conf" }
local ENGINES = { { "m3wal", "Material You palette, calculated from the image" }, { "warnaza", "Only colors that really exist in the image" } }
local VARIANTS = { "auto", "content", "vibrant", "expressive", "neutral", "tonalspot", "fidelity", "monochrome" }
local TABS = { { "Appearance", "cat-graphics" }, { "Bar", "cat-all" }, { "Shortcuts", "keyboard" }, { "Behavior", "cat-settings" }, { "Updates", "refresh" }, { "About", "computer" } }

-- tetap diingat saat Yazna memuat ulang, supaya jendela terbuka lagi dengan warna baru
local keep = y.persist("settings", { open = false, tab = "Appearance", busy = false, width = 560 }, { disk = false })      -- width: lebar isi, mengikuti jendelanya
local s = y.state { rev = 0, has = { m3wal = true } }
local window

local function read(key)
  local text = y.read(CONF[T.engine]) or ""
  return ("\n" .. text):match("\n" .. key .. " *= *([^\n]*)")
end
-- jalankan mesin dengan wallpaper sekarang. set = { kunci = nilai } ditulis ke config-nya dulu.
local function apply(engine, set, flags)
  if keep.busy or not T.wallpaper then return end
  keep.busy = true
  local cmd = {}
  for k, v in pairs(set or {}) do cmd[#cmd + 1] = "sed -i " .. U.q(("s/^%s *=.*/%s = %s/"):format(k, k, v)) .. " " .. U.q(CONF[engine]) end
  cmd[#cmd + 1] = engine .. " " .. (flags or "") .. " " .. U.q(T.wallpaper) .. " >/dev/null 2>&1"
  -- dilepas dari Yazna (y.exec, bukan y.spawn): Yazna memuat ulang di tengah jalan, dan mesinnya tidak boleh ikut berhenti
  cmd[#cmd + 1] = "yazna msg settings-done >/dev/null 2>&1"
  y.exec(table.concat(cmd, "; "))
end
y.on("settings-done", function() keep.busy, s.rev = false, s.rev + 1 end)      -- rev: baca ulang config walau warnanya tidak berubah

local function label(title, note)
  return y.column { grow = 1, gap = 2, y.text { text = title, size = 13, weight = "bold" }, y.text { text = note, size = 11, fg = T.on_surface_variant } }
end
local function choice(text, on, fn, p)
  p = p or {}
  p.height, p.radius, p.justify, p.transition = 32, 16, "center", 120
  p.bg, p.hover, p.on_click = on and U.active or U.tile, { bg = on and U.active or U.tile_hover }, function() if not on then fn() end end
  p[1] = y.text { text = text, size = 11, weight = on and "bold" or "normal", fg = on and T.pick(T.on_primary_container, T.on_surface) or T.on_surface_variant }
  return y.row(p)
end
-- slider dari min sampai max; disimpan saat dilepas
local function range(title, note, key, min, max, step, flags)
  local st = y.state { v = tonumber(read(key)) or min }
  local function at(f) return min + math.floor(f * (max - min) / step + 0.5) * step end
  return y.column { gap = 10,
    y.row { label(title, note), y.text { size = 12, text = function() return (step < 1 and "%.1f" or "%d"):format(st.v) end } },
    y.slider { grow = 1, height = 18, knob = 16, thickness = 6, bg = U.tile_hover, fg = T.primary,
      value = function() return (st.v - min) / (max - min) end, on_change = function(f) st.v = at(f) end,
      on_done = function() apply(T.engine, { [key] = (step < 1 and "%.1f" or "%d"):format(st.v) }, flags) end } }
end

local page = {}
function page.Appearance()
  local r = { gap = 18, label("Color engine", "How colors are taken from the wallpaper") }
  local list = { gap = 8, children = function()
    local rows = {}
    for i, e in ipairs(ENGINES) do
      local on, has = T.engine == e[1], s.has[e[1]]
      rows[i] = y.row { height = 56, radius = 16, padding = { 0, 16 }, gap = 12, transition = 120, bg = on and U.active or U.tile, hover = { bg = on and U.active or U.tile_hover },
        on_click = function() if has and not on then apply(e[1]) end end,
        y.column { grow = 1, gap = 2, y.text { text = e[1], size = 13, weight = "bold" },
          y.text { text = has and e[2] or "Not installed", size = 11, fg = T.on_surface_variant } },
        on and U.icon("check", 18) }
    end
    return rows
  end }
  r[#r + 1] = y.column(list)
  if T.engine == "m3wal" then
    local now, g = (read("variant") or "content"):lower(), { columns = 4, gap = 8 }
    for i, v in ipairs(VARIANTS) do g[i] = choice(v:sub(1, 1):upper() .. v:sub(2), v == now, function() apply("m3wal", { variant = v }) end) end
    r[#r + 1] = U.line()
    r[#r + 1] = label("Color variant", "Character of the Material You palette")
    r[#r + 1] = y.grid(g)
  end
  return y.column(r)
end
---------------------------------------------------------------- bar
local WIDTH, GAP, COL = 560, 8, 134               -- lebar isi, jarak antar kolom, lebar kolom; dihitung ulang di page.Bar
local HEAD, CHIP, STEP = 30, 26, 29               -- tinggi judul kolom, tinggi modul, jarak antar modul
local NAME = {}
for _, m in ipairs(B.MODULES) do NAME[m[1]] = m[2] end

-- Latar preview: salinan kecil wallpaper, dibuat sekali. Aslinya tidak dibuka di sini, karena PNG 4K butuh 33 MB
-- dan setengah detik lebih setiap kali tab ini dibuka atau gaya bar diganti.
local shot, asked = y.state { src = false }, false
local function backdrop()
  if not T.wallpaper then return end
  local dir = HOME .. "/.cache/yazna/preview/"
  local dst = dir .. T.wallpaper:gsub("/", "_") .. ".jpg"
  local f = io.open(dst)
  if f then f:close(); shot.src = dst end
  y.spawn(("[ %s -nt %s ] || { mkdir -p %s; command -v magick >/dev/null && M=magick || M=convert; nice $M %s'[0]' -resize 1200x -quality 88 %s && mv %s %s; }")
    :format(U.q(dst), U.q(T.wallpaper), U.q(dir), U.q(T.wallpaper), U.q(dst .. ".tmp.jpg"), U.q(dst .. ".tmp.jpg"), U.q(dst)),
    function(_, code) if code == 0 then shot.src = dst end end)
end
-- bar yang sesungguhnya, dikecilkan. Lapisan di atasnya menahan klik supaya tombolnya tidak ikut terbuka.
local function preview()
  local mw = y.monitors()[1].width
  local k, h = WIDTH / mw, B.style().height
  local H = math.floor(math.min(120, 64 * WIDTH / 560))
  local bar = require("bar").preview(mw)
  bar:set("scale", k)
  return y.stack { width = WIDTH, height = H, radius = 12, clip = true, bg = T.surface_container_high,
    y.image { src = function() return shot.src or nil end, visible = function() return shot.src ~= false end, width = WIDTH, height = WIDTH * 9 / 16, fit = "cover", x = 0, y = B.top() and 0 or H - WIDTH * 9 / 16 },
    y.box { x = (WIDTH - mw) / 2, y = B.top() and (h * k - h) / 2 or H - (h * k + h) / 2, width = mw, height = h, bar },
    y.box { place = "fill", on_click = function() end, on_scroll = function() end, on_enter = function() end } }
end

-- gambar kecil tiap gaya: hanya bentuknya
local function sketch(id)
  local bar, dot = T.surface_container_lowest, T.primary
  local W, f = 118, (COL - 16) / 118              -- digambar untuk lebar 118, lalu direntangkan; tingginya paling banyak 1,5 kali
  local g = math.min(1.5, f)
  local H = math.floor(38 * g)
  local function at(x, w, h, up, radius, color)
    return y.box { x = x * f, y = B.top() and up * g or H - (h + up) * g, width = w * f, height = h * g, radius = radius * g, bg = color or bar }
  end
  local r = { width = W * f, height = H, radius = 8, clip = true, bg = y.alpha(T.primary, 0.35) }
  if id == "islands" then r[1], r[2], r[3] = at(5, 26, 9, 5, 4.5), at(W / 2 - 10, 20, 9, 5, 4.5), at(W - 39, 34, 9, 5, 4.5)
  elseif id == "full" then r[1] = at(0, W, 10, 0, 0)
  elseif id == "floating" then r[1] = at(5, W - 10, 10, 5, 5)
  else r[1], r[2], r[3], r[4] = at(0, W, 11, 0, 0), at(14, 22, 5, 3, 2.5, dot), at(W - 38, 8, 5, 3, 2.5, dot), at(W - 27, 11, 5, 3, 2.5, dot) end
  return y.stack(r)
end
local function styles()
  local g = { gap = GAP }
  for i, st in ipairs(B.STYLES) do
    local on = B.style().id == st.id
    g[i] = y.column { width = COL, border_width = 1.5, border = on and T.primary or "#00000000", padding = 8, gap = 6, radius = 14, transition = 120, bg = on and U.active or U.tile, hover = { bg = on and U.active or U.tile_hover },
      on_click = function() B.set_style(st.id) end,
      sketch(st.id), y.text { text = st.name, size = 11, weight = on and "bold" or "normal" } }
  end
  return y.row(g)
end

-- susunan modul: seret, atau klik lalu pakai tombol panah
local pickd = y.state { id = false }              -- modul yang dipilih
local drag = y.state { id = false, x = 0, y = 0, col = 0, at = 0 }
local function shift(dz, di)
  local id = pickd.id
  local zone, i = B.zone_of(id or "")
  if not zone then return end
  local z
  for k, v in ipairs(B.ZONES) do if v[1] == zone then z = k end end
  if dz ~= 0 then if B.ZONES[z + dz] then B.put(id, B.ZONES[z + dz][1]) end
  elseif i + di >= 1 and i + di <= #B.layout()[zone] then B.put(id, zone, di > 0 and i + 2 or i - 1) end
end
local function arrow(icon, tip, dz, di)
  return y.row { width = 30, height = 30, radius = 15, justify = "center", tooltip = tip, bg = U.tile, hover = { bg = U.tile_hover }, transition = 120,
    opacity = function() return pickd.id and 1 or 0.4 end, on_click = function() shift(dz, di) end, U.icon(icon, 16) }
end
local function chip(id, col, i)
  local x0, y0 = (col - 1) * (COL + GAP) + 8, HEAD + (i - 1) * STEP
  local from
  return y.row { x = 8, y = y0, width = COL - 16, height = CHIP, radius = 10, padding = { 0, 10 }, transition = 120,
    opacity = function() return drag.id == id and 0.35 or 1 end,
    bg = function() return pickd.id == id and U.active or U.tile end, hover = { bg = function() return pickd.id == id and U.active or U.tile_hover end },
    on_drag = function(e)
      from = from or { e.x, e.y }
      if not drag.id and math.abs(e.x - from[1]) + math.abs(e.y - from[2]) < 6 then return end
      local px, py = x0 + e.x, y0 + e.y
      drag.x, drag.y = px - from[1], py - from[2]
      local c = math.max(1, math.min(4, math.floor((px + GAP / 2) / (COL + GAP)) + 1))
      drag.col = c
      drag.at = math.max(1, math.min(#y.untracked(B.layout)[B.ZONES[c][1]] + 1, math.floor((py - HEAD) / STEP + 0.5) + 1))
      drag.id = id
    end,
    on_release = function()
      from = nil
      if drag.id then
        local c, at = drag.col, drag.at
        drag.id = false
        pickd.id = id
        B.put(id, B.ZONES[c][1], at)
      else pickd.id = pickd.id ~= id and id end
    end,
    y.text { text = NAME[id], size = 11 } }
end
local function board()
  local l, most = B.layout(), 6
  for _, v in pairs(l) do most = math.max(most, #v) end
  local H = HEAD + most * STEP + 5
  local r = { width = WIDTH, height = H }
  for c, z in ipairs(B.ZONES) do
    local col = { x = (c - 1) * (COL + GAP), y = 0, width = COL, height = H, radius = 14, border_width = 1.5, transition = 100,
      bg = z[1] ~= "hidden" and y.alpha(T.on_surface, 0.05) or nil,
      border = function() return drag.id and drag.col == c and T.primary or z[1] == "hidden" and T.outline_variant or "#00000000" end,
      y.text { x = 12, y = 9, text = z[2], size = 11, fg = T.on_surface_variant } }
    for i, id in ipairs(l[z[1]]) do col[#col + 1] = chip(id, c, i) end
    r[c] = y.stack(col)
  end
  -- garis tempat modul akan masuk, dan modul yang sedang diseret
  r[#r + 1] = y.box { width = COL - 16, height = 2, radius = 1, bg = T.primary, visible = function() return drag.id ~= false end,
    x = function() return (math.max(1, drag.col) - 1) * (COL + GAP) + 8 end, y = function() return HEAD + (math.max(1, drag.at) - 1) * STEP - 3 end }
  r[#r + 1] = y.row { width = COL - 16, height = CHIP, radius = 10, padding = { 0, 10 }, bg = T.primary, visible = function() return drag.id ~= false end,
    x = function() return drag.x end, y = function() return drag.y end, y.text { size = 11, weight = "bold", fg = T.on_primary, text = function() return NAME[drag.id] or "" end } }
  return y.stack(r)
end

function page.Bar()
  if not asked then asked = true; backdrop() end
  WIDTH = keep.width
  COL = (WIDTH - 3 * GAP) / 4
  local top, dots = B.top(), B.spaces() == "dots"
  return y.column { gap = 12, preview(), styles(),
    y.row { gap = 6,
      y.column { grow = 1, gap = 2, y.text { text = "Layout", size = 13, weight = "bold" },
        y.text { size = 11, fg = T.on_surface_variant, text = function() return pickd.id and NAME[pickd.id] .. " selected, use the arrows" or "Drag a module, or click it and use the arrows" end } },
      arrow("chevron-left", "Move left", -1, 0), arrow("chevron-right", "Move right", 1, 0), arrow("chevron-up", "Move up", 0, -1), arrow("chevron-down", "Move down", 0, 1),
      choice("Reset", false, function() pickd.id = false; B.reset() end, { padding = { 0, 14 } }) },
    board(),
    y.row { gap = 6, y.text { text = "Position", size = 12, weight = "bold" }, y.box { width = 4 },
      choice("Bottom", not top, function() B.set_top(false) end, { padding = { 0, 14 } }), choice("Top", top, function() B.set_top(true) end, { padding = { 0, 14 } }),
      y.box { grow = 1 }, y.text { text = "Workspaces", size = 12, weight = "bold" }, y.box { width = 4 },
      choice("Dots", dots, function() B.set_spaces("dots") end, { padding = { 0, 14 } }), choice("Numbers", not dots, function() B.set_spaces("numbers") end, { padding = { 0, 14 } }) } }
end
function page.Behavior()
  local now = read("mode") or "auto"
  local modes = { gap = 6 }
  for i, m in ipairs { "light", "dark", "auto" } do modes[i] = choice(m:sub(1, 1):upper() .. m:sub(2), m == now, function() apply(T.engine, { mode = m }) end, { width = 64 }) end
  local r = { gap = 18, y.row { label("Mode", "Light or dark theme"), y.row(modes) }, U.line(),
    range("Brightness threshold", "Auto mode: darker images than this get the dark theme", "brightness_threshold", 0, 255, 1) }
  if T.engine == "warnaza" then
    r[#r + 1] = U.line()
    r[#r + 1] = range("Bin size", "Lower is closer to the original pixels", "bin_size", 1, 16, 1, "--no-cache")
    r[#r + 1] = U.line()
    r[#r + 1] = range("Delta min", "Minimum lightness difference between colors", "delta_min", 0, 20, 0.5, "--no-cache")
  end
  return y.column(r)
end
page.Shortcuts = require "panel.pintasan"
local update = require "panel.pembaruan"
update.recolor = function() apply(T.engine) end
page.Updates = function() return update.page(keep.width) end
function page.About()
  local function row(a, b) return y.row { y.text { text = a, grow = 1, size = 12, fg = T.on_surface_variant }, y.text { text = b, size = 12 } } end
  return y.column { gap = 14, label("Openbox Dynamic", "Openbox with colors from your wallpaper"), U.line(),
    row("Window manager", "Openbox"), row("Desktop shell", "Yazna"), row("Color engine", T.engine), row("Theme", T.dark and "Dark" or "Light"),
    row("Wallpaper", (T.wallpaper or "-"):match("[^/]*$")) }
end

window = y.window { title = "Settings", class = "yazna-settings", width = 780, height = 560, open = false,
  on_close = function() keep.open, keep.width = false, 560 end,
  on_key = function(e) if e.key == "Escape" then window:close(); return true end end,
  build = function()
    keep.open = true
    local measured
    local side = { width = 176, padding = 12, gap = 4, bg = U.tile }
    for i, t in ipairs(TABS) do
      local function on() return keep.tab == t[1] end
      side[i] = y.row { height = 40, radius = 20, padding = { 0, 14 }, gap = 10, transition = 120, on_click = function() keep.tab = t[1] end,
        bg = function() return on() and U.active or "#00000000" end, hover = { bg = function() return on() and U.active or U.tile_hover end },
        U.icon(t[2], 18), y.text { text = t[1], size = 12, weight = function() return on() and "bold" or "normal" end } }
    end
    return y.stack { U.gradient(140, U.SHEET, 0), y.row { align = "stretch", y.column(side),
      y.column { grow = 1, padding = { 1, 22, 18, 22 }, gap = 16,
        -- pengukur: isi dibuat ulang selebar jendelanya saat jendela dibesarkan atau dikecilkan
        y.canvas { height = 1, draw = function(_, w)
          w = math.floor(w)
          if w > 0 and w ~= measured then measured = w; y.after(0.03, function() if measured == w then keep.width = w end end) end
        end },
        y.row { height = 24, y.text { text = function() return keep.tab end, size = 17, weight = "bold", grow = 1 },
          y.text { text = "Applying…", size = 11, fg = T.on_surface_variant, visible = function() return keep.busy end } },
        y.scroll { grow = 1, children = function() local _ = s.rev; return { page[keep.tab]() } end } } } }
  end }
y.spawn("command -v m3wal; command -v warnaza", function(out) s.has = { m3wal = (out or ""):find("m3wal") ~= nil, warnaza = (out or ""):find("warnaza") ~= nil } end)
-- Yazna 0.4.9 memakai ulang jendela yang sedang terbuka, jadi ukuran dan maximize-nya tetap.
-- Versi lama membuat jendela baru, dan itu harus ditunda sebentar supaya keyboard-nya tidak ikut mati.
if keep.open and y.version then window:open()
elseif keep.open then y.after(0.05, function() if not window.is_open then window:open() end end) end
y.on("settings", function() if window.is_open then window:close() else window:open() end end)
return window
