-- settings.lua — jendela pengaturan warna: mesin, varian, dan mode.   yazna msg settings
-- Semua pilihan disimpan di config mesinnya sendiri (m3-colors.conf / warnaza.conf), lalu langsung diterapkan.
local y = yazna
local T, U = require "tema", require "ui"
local HOME = os.getenv("HOME")
local CONF = { m3wal = HOME .. "/.config/m3-colors/m3-colors.conf", warnaza = HOME .. "/.config/warnaza/warnaza.conf" }
local ENGINES = { { "m3wal", "Material You palette, calculated from the image" }, { "warnaza", "Only colors that really exist in the image" } }
local VARIANTS = { "auto", "content", "vibrant", "expressive", "neutral", "tonalspot", "fidelity", "monochrome" }
local TABS = { { "Appearance", "cat-graphics" }, { "Behavior", "cat-settings" }, { "About", "computer" } }

-- tetap diingat saat Yazna memuat ulang, supaya jendela terbuka lagi dengan warna baru
local keep = y.persist("settings", { open = false, tab = "Appearance", busy = false }, { disk = false })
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
function page.About()
  local function row(a, b) return y.row { y.text { text = a, grow = 1, size = 12, fg = T.on_surface_variant }, y.text { text = b, size = 12 } } end
  return y.column { gap = 14, label("Openbox Dynamic", "Openbox with colors from your wallpaper"), U.line(),
    row("Window manager", "Openbox"), row("Desktop shell", "Yazna"), row("Color engine", T.engine), row("Theme", T.dark and "Dark" or "Light"),
    row("Wallpaper", (T.wallpaper or "-"):match("[^/]*$")) }
end

window = y.window { title = "Settings", class = "yazna-settings", width = 660, height = 440, open = false,
  on_close = function() keep.open = false end,
  on_key = function(e) if e.key == "Escape" then window:close(); return true end end,
  build = function()
    keep.open = true
    local side = { width = 176, padding = 12, gap = 4, bg = U.tile }
    for i, t in ipairs(TABS) do
      local function on() return keep.tab == t[1] end
      side[i] = y.row { height = 40, radius = 20, padding = { 0, 14 }, gap = 10, transition = 120, on_click = function() keep.tab = t[1] end,
        bg = function() return on() and U.active or "#00000000" end, hover = { bg = function() return on() and U.active or U.tile_hover end },
        U.icon(t[2], 18), y.text { text = t[1], size = 12, weight = function() return on() and "bold" or "normal" end } }
    end
    return y.stack { U.gradient(140, U.SHEET, 0), y.row { align = "stretch", y.column(side),
      y.column { grow = 1, padding = { 18, 22 }, gap = 16,
        y.row { height = 24, y.text { text = function() return keep.tab end, size = 17, weight = "bold", grow = 1 },
          y.text { text = "Applying…", size = 11, fg = T.on_surface_variant, visible = function() return keep.busy end } },
        y.scroll { grow = 1, children = function() local _ = s.rev; return { page[keep.tab]() } end } } } }
  end }
y.spawn("command -v m3wal; command -v warnaza", function(out) s.has = { m3wal = (out or ""):find("m3wal") ~= nil, warnaza = (out or ""):find("warnaza") ~= nil } end)
-- ditunda sebentar: kalau dibuka selagi memuat ulang, jendela lama ikut mematikan keyboard jendela ini
if keep.open then y.after(0.05, function() if not window.is_open then window:open() end end) end
y.on("settings", function() if window.is_open then window:close() else window:open() end end)
return window
