-- menu.lua — start menu: rel ikon kategori di kiri, daftar aplikasi di kanan, pencarian di bawah dekat bar.
-- Ketik untuk mencari. Panah + Enter memilih, Page Up/Down pindah kategori, klik kanan menambah ke Favorites.
local y = yazna
local T, U, S = require "tema", require "ui", require "pengaturan"
local WIDTH, HEIGHT, RAIL = 430, 560, 60
local MAX = 14                          -- jumlah favorit
-- isi awal Favorites, dicari yang terpasang (nama file .desktop). Selanjutnya cukup klik kanan sebuah aplikasi.
local FIRST = { "firefox", "brave-browser", "google-chrome", "chromium", "zen", "pcmanfm", "org.kde.dolphin", "Alacritty", "code", "nvim",
  "org.telegram.desktop", "telegram", "discord", "spotify", "vlc", "mpv", "gimp", "libreoffice-writer", "thunderbird" }

local RULES = {      -- urutan = prioritas pencocokan dan urutan tampil
  { "Internet", "Network WebBrowser Email InstantMessaging Chat" },
  { "Multimedia", "AudioVideo Audio Video Music Player Recorder" },
  { "Office", "Office WordProcessor Spreadsheet Presentation Calendar ContactManagement" },
  { "Graphics", "Graphics Photography Viewer 2DGraphics 3DGraphics" },
  { "Development", "Development IDE Debugger RevisionControl WebDevelopment" },
  { "Games", "Game Emulator ArcadeGame BoardGame CardGame" },
  { "System", "System TerminalEmulator FileManager Monitor PackageManager" },
  { "Settings", "Settings Preferences DesktopSettings HardwareSettings" },
  { "Education", "Science Education Math Astronomy Chemistry" },
  { "Utilities", "Utility Archiving Accessibility Clock Calculator" },
  { "Other", "" },
}
local function category(app)
  local has = {}
  for c in app.categories:gmatch("[^;]+") do has[c] = true end
  for _, r in ipairs(RULES) do
    for k in r[2]:gmatch("%S+") do if has[k] then return r[1] end end
  end
  return "Other"
end

---------------------------------------------------------------- data
local m = y.state { page = "Favorites", cats = {}, list = {}, query = false, sel = 0 }
local saved = y.persist("menu", { pins = false })
local by_id, groups, menu = {}, {}, nil

local function favorites()
  local r = {}
  for _, id in ipairs(saved.pins or {}) do if by_id[id] and #r < MAX then r[#r + 1] = by_id[id] end end
  return r
end
local function is_favorite(id)
  for _, x in ipairs(saved.pins or {}) do if x == id then return true end end
  return false
end
local function open_page(name)
  m.page, m.query, m.sel = name, false, 0
  m.list = name == "Favorites" and favorites() or groups[name] or {}
end
local function toggle_favorite(a)
  local r, had = {}, false
  for _, x in ipairs(saved.pins or {}) do if x == a.id then had = true elseif by_id[x] then r[#r + 1] = x end end
  if not had then r[#r + 1] = a.id end
  saved.pins = r
  if m.page == "Favorites" and not m.query then open_page("Favorites") end
end

local function gather()
  by_id, groups = {}, { All = {} }
  for _, a in ipairs(y.apps()) do
    by_id[a.id] = a
    local c = category(a)
    groups[c] = groups[c] or {}
    table.insert(groups[c], a)
    table.insert(groups.All, a)
  end
  local cats = { "Favorites", "All" }
  for _, r in ipairs(RULES) do if groups[r[1]] then cats[#cats + 1] = r[1] end end
  for _, l in pairs(groups) do table.sort(l, function(a, b) return a.name:lower() < b.name:lower() end) end
  m.cats = cats
  if not saved.pins then
    local r = {}
    for _, id in ipairs(FIRST) do if by_id[id] and #r < MAX then r[#r + 1] = id end end
    saved.pins = r
  end
end
local function launch(a) if a then menu:close(); y.launch(a) end end

---------------------------------------------------------------- keyboard
local nodes = {}
local function cards() return m.page == "Favorites" and not m.query end      -- favorit tampil dua kolom
local function key(e)
  local k, n = e.key, #m.list
  if k == "Next" or k == "Prior" then            -- Page Down, Page Up
    local i = 1
    for j, c in ipairs(m.cats) do if c == m.page then i = j end end
    open_page(m.cats[(i - 1 + (k == "Next" and 1 or -1)) % #m.cats + 1])
    return true
  end
  local step = cards() and 2 or 1
  local d = k == "Down" and step or k == "Up" and -step or cards() and m.sel > 0 and (k == "Right" and 1 or k == "Left" and -1)
  if not d or n == 0 then return end
  m.sel = m.sel == 0 and (d > 0 and 1 or n) or math.max(1, math.min(n, m.sel + d))
  if nodes[m.sel] then nodes[m.sel]:reveal() end
  return true
end

---------------------------------------------------------------- potongan
local HOVER, ACTIVE = y.alpha(T.on_surface, 0.08), T.pick(T.primary_container, y.alpha(T.primary, 0.2))
local ON_ACTIVE = T.pick(T.on_primary_container, T.on_surface)
local target
local context = y.menu(function()
  local on, full = is_favorite(target.id), #favorites() >= MAX
  return { { "Open", function() launch(target) end },
    { on and "Remove from Favorites" or full and "Favorites is full" or "Add to Favorites", function() toggle_favorite(target) end,
      disabled = full and not on } }
end, { style = { width = 190, bg = T.surface_container_high, fg = T.on_surface, hover = T.surface_container_highest, border = T.outline_variant, radius = 10 } })

local function app(a, i, card)
  local size = card and 28 or 26
  return y.row { height = card and 50 or 42, radius = card and 14 or 10, padding = { 0, 12 }, gap = 12, transition = 110,
    width = card and 169 or nil, ref = function(n) nodes[i] = n end,
    bg = function() return m.sel == i and ACTIVE or card and U.tile or "#00000000" end,
    hover = { bg = card and U.tile_hover or HOVER },
    on_click = function(e) if e.button == 3 then target = a; context:open(e.node) else launch(a) end end,
    y.icon(y.icon_path(a.icon, size) and a.icon or "application-x-executable", size),
    y.text { text = a.name, size = 12, grow = 1, fg = function() return m.sel == i and ON_ACTIVE or T.on_surface end } }
end

local function rail_item(name)
  local on = function() return m.page == name and not m.query end
  return y.row { width = 44, height = 34, radius = 17, justify = "center", transition = 140, tooltip = name,
    bg = function() return on() and ACTIVE or "#00000000" end, hover = { bg = function() return on() and ACTIVE or HOVER end },
    on_click = function() open_page(name) end,
    y.svg("cat-" .. name:lower(), 20, { fg = function() return on() and ON_ACTIVE or T.on_surface_variant end }) }
end

---------------------------------------------------------------- isi
local BODY = HEIGHT - 136
local function content()
  nodes = {}
  local list = m.list
  if #list == 0 then
    return y.column { height = BODY, justify = "center", align = "center", gap = 10,
      U.icon(m.query and "search" or "cat-favorites", 34, T.outline_variant),
      y.text { text = m.query and "Nothing found" or "Right-click an app to add it here", fg = T.on_surface_variant } }
  end
  local card = cards()
  local r = card and { columns = 2, gap = 8 } or { gap = 0 }
  for i, a in ipairs(list) do r[i] = app(a, i, card) end
  if card then return y.scroll { height = BODY, y.grid(r) } end
  r.height = BODY
  return y.scroll(r)
end

menu = y.popup { anchor = "bottom-left", margin = { 0, 0, 52, 10 }, on_key = key,
  build = function()
    gather()
    open_page("Favorites")
    local search = y.input { grow = 1, placeholder = "Search", size = 13, placeholder_fg = T.on_surface_variant,
      on_change = function(q)
        if q:match("^%s*$") then open_page(m.page) else m.query, m.list, m.sel = q, y.search(q), 1 end
      end,
      on_submit = function() launch(m.list[m.sel]) end }
    local rail = { width = RAIL, padding = { 12, 0 }, gap = 3, align = "center", bg = y.alpha(T.on_surface, 0.05) }
    for _, c in ipairs(m.cats) do rail[#rail + 1] = rail_item(c) end
    rail[#rail + 1] = y.box { grow = 1 }
    rail[#rail + 1] = y.row { width = 44, height = 34, radius = 17, justify = "center", bg = "#00000000", hover = { bg = T.error_container }, transition = 140,
      tooltip = "Power", on_click = function() require("panel.daya"):open() end, U.icon("power", 20, T.on_surface_variant) }
    return U.card { width = WIDTH, height = HEIGHT, dir = "row", align = "stretch",
      y.column(rail),
      y.column { grow = 1, padding = { 16, 12, 12, 12 }, gap = 12,
        y.row { height = 40, padding = { 0, 4 },
          y.column { grow = 1, gap = 0,
            y.text { size = 18, weight = "bold", text = function() return m.query and "Search" or m.page == "All" and "All apps" or m.page end },
            y.text { size = 10, fg = T.on_surface_variant, text = function() return #m.list .. (#m.list == 1 and " app" or " apps") end } },
          y.image { src = S.foto, width = 34, height = 34, fit = "cover", radius = 17 } },
        y.column { children = function() return { content() } end },
        y.row { height = 44, radius = 22, padding = { 0, 16 }, gap = 10, bg = y.alpha(T.on_surface, 0.09), U.icon("search", 18, T.on_surface_variant), search } } }
  end }
y.on("menu", function() menu:toggle() end)
return menu
