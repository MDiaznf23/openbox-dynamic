-- notifikasi.lua — pengganti dunst: popup di pojok kanan atas + pusat notifikasi.   yazna msg dnd
local y = yazna
local T, U, B = require "tema", require "ui", require "tata"
local nt = y.notifications
local panel = y.state { open = false }       -- popup di layar minggir selama pusat notifikasi terbuka
nt.timeout = { [0] = 4, [1] = 8, [2] = 0 }

---------------------------------------------------------------- popup
local function popup(n)
  local crit = function() return n.urgency == 2 end
  local low = function() return n.urgency == 0 end
  local fg = function() return crit() and T.on_error_container or low() and T.on_surface_variant or T.on_surface end
  return y.row { width = 350, radius = 16, padding = 12, gap = 12, align = "start", border_width = 1,
    bg = function() return crit() and T.error_container or T.surface_container_lowest end,
    border = function() return crit() and T.error or T.outline_variant end,
    -- kiri: tutup, tengah: jalankan aksi, kanan: tutup semua (sama seperti dunstrc)
    on_click = function(e)
      if e.button == 2 then nt:invoke(n.id) elseif e.button == 3 then for _, p in ipairs(nt.popups) do nt:dismiss(p.id) end else nt:dismiss(n.id) end
    end,
    y.image { width = 48, height = 48, radius = 8, visible = function() return n.pixels ~= false or n.icon ~= false end,
      src = function() return n.icon or nil end, pixels = function() return n.pixels end },
    y.column { grow = 1, gap = 3,
      y.text { text = function() return n.summary end, size = 13, weight = "bold", fg = fg },
      y.text { text = function() return n.body end, size = 12, fg = fg, wrap = true,
        width = function() return (n.pixels or n.icon) and 264 or 324 end, visible = function() return n.body ~= "" end },
      y.bar { height = 4, radius = 2, bg = T.outline_variant, fg = T.primary, value = function() return n.value or 0 end,
        visible = function() return n.value ~= false end },
      y.row { gap = 6, visible = function() return #n.actions > 0 end, children = function()
        local r = {}
        for i, a in ipairs(n.actions) do
          r[i] = y.row { padding = { 5, 12 }, radius = 13, bg = y.alpha(T.primary, 0.18), hover = { bg = y.alpha(T.primary, 0.32) },
            on_click = function() nt:invoke(n.id, a.key) end, y.text { text = a.label, size = 11 } }
        end
        return r
      end } } }
end
y.overlay { anchor = "top-right", margin = { 15 + (B.top() and B.style().height or 0), 15, 0, 0 }, when = function() return #nt.popups > 0 and not panel.open end, build = function()
  return y.column { gap = 8, each = { key = "id", build = popup, items = function()
    local r = {}
    for i = 1, math.min(5, #nt.popups) do r[i] = nt.popups[i] end
    return r
  end } }
end }
y.on("dnd", function() nt.dnd = not nt.dnd; return nt.dnd and "on" or "off" end)

---------------------------------------------------------------- pusat notifikasi
-- Satu kartu per aplikasi: yang terbaru terlihat, sisanya dibuka dengan klik judul kartunya.
local WIDTH = 350
local st = y.state { open = {}, now = os.time() }       -- open: aplikasi yang kartunya terbuka

local function all()                    -- yang masih tampil di layar ikut terdaftar
  local r = {}
  for _, n in ipairs(nt.popups) do r[#r + 1] = n end
  for _, n in ipairs(nt.history) do r[#r + 1] = n end
  return r
end
local function groups()
  local list, by = {}, {}
  for _, n in ipairs(all()) do
    local g = by[n.app]
    if not g then g = { app = n.app, items = {} }; by[n.app] = g; list[#list + 1] = g end
    g.items[#g.items + 1] = n
  end
  return list
end
local function remove(items)
  local gone = {}
  for _, n in ipairs(items) do gone[n.id] = true; nt:dismiss(n.id) end
  local r = {}
  for _, n in ipairs(nt.history) do if not gone[n.id] then r[#r + 1] = n end end
  nt.history = r
end
local function toggle(app)
  local o = {}
  for k, v in pairs(st.open) do o[k] = v end
  o[app] = not o[app] or nil
  st.open = o
end

local function ago(t)
  local d = math.max(0, st.now - t)
  if d < 60 then return "now" elseif d < 3600 then return math.floor(d / 60) .. "m" elseif d < 86400 then return math.floor(d / 3600) .. "h" end
  return os.date("%d %b", t)
end
local function app_icon(name)
  local a = y.window_app(name)
  local icon = a and y.icon_path(a.icon, 20) and a.icon or y.icon_path(name:lower(), 20) and name:lower()
  return icon and y.icon(icon, 20) or U.icon("bell", 18, T.on_surface_variant)
end
local function small(icon, fn, tip)
  return y.row { width = 24, height = 24, radius = 12, justify = "center", bg = "#00000000", hover = { bg = y.alpha(T.on_surface, 0.12) }, transition = 100,
    tooltip = tip, on_click = fn, U.icon(icon, 15, T.on_surface_variant) }
end

-- klik: jalankan aksi bawaan notifikasinya, atau munculkan window aplikasinya
local center
local function open(n, live)
  if live and n.default then nt:invoke(n.id); center:close(); return end
  local want = n.app:lower()
  for _, w in ipairs(y.wm.windows) do
    if w.class ~= "" and (w.class:lower():find(want, 1, true) or want:find(w.class:lower(), 1, true)) then
      center:close()
      y.wm.focus(w.id)
      return
    end
  end
end

local function entry(n, live)
  local photo = n.icon and not n.icon:find("/icons/", 1, true) and n.icon      -- foto pengirim, sampul, tangkapan layar
  local crit = n.urgency == 2
  local buttons = { gap = 6, padding = { 5, 0, 1, 0 } }
  if live then
    for i, a in ipairs(n.actions) do
      buttons[i] = y.row { padding = { 5, 12 }, radius = 13, bg = y.alpha(T.primary, 0.18), hover = { bg = y.alpha(T.primary, 0.32) },
        on_click = function() nt:invoke(n.id, a.key) end, y.text { text = a.label, size = 11 } }
    end
  end
  return y.row { padding = { 7, 6, 7, 10 }, gap = 10, radius = 10, align = "start", transition = 100,
    bg = crit and T.error_container or "#00000000", hover = { bg = crit and T.error_container or y.alpha(T.on_surface, 0.06) },
    on_click = function(e) if e.button == 2 then remove { n } else open(n, live) end end,
    photo and y.image { src = photo, width = 36, height = 36, radius = 10, fit = "cover" },
    y.column { grow = 1, gap = 2,
      y.text { text = n.summary, size = 12, weight = "bold", fg = crit and T.on_error_container or T.on_surface },
      n.body ~= "" and y.text { text = n.body, size = 11, wrap = true, width = WIDTH - 110 - (photo and 46 or 0),
        fg = crit and T.on_error_container or T.on_surface_variant },
      #buttons > 0 and y.row(buttons) },
    y.text { text = function() return ago(n.time) end, size = 10, padding = { 2, 0 }, fg = crit and T.on_error_container or T.on_surface_variant },
    small("close", function() remove { n } end) }
end

local function card(g)
  local live = {}
  for _, n in ipairs(nt.popups) do live[n.id] = true end
  local count, opened = #g.items, st.open[g.app]
  local r = { bg = U.tile, radius = 16, padding = 6, gap = 2,
    y.row { height = 32, padding = { 0, 0, 0, 10 }, gap = 9, radius = 10, on_click = function() if count > 1 then toggle(g.app) end end,
      app_icon(g.app), y.text { text = g.app, size = 11, fg = T.on_surface_variant, max_width = 180 },
      count > 1 and y.row { height = 18, radius = 9, padding = { 0, 7 }, bg = y.alpha(T.primary, 0.2), y.text { text = count, size = 10, weight = "bold" } },
      y.box { grow = 1 },
      count > 1 and small(opened and "chevron-up" or "chevron-down", function() toggle(g.app) end),
      count > 1 and small("clear-all", function() remove(g.items) end, "Clear " .. g.app) } }
  for i = 1, opened and count or 1 do r[#r + 1] = entry(g.items[i], live[g.items[i].id]) end
  return y.column(r)
end

center = U.corner("notifications", { on_close = function() panel.open = false end, build = function()
  panel.open = true
  st.open, st.now = {}, os.time()
  y.every(30, function() st.now = os.time() end)
  local total = function() return #nt.popups + #nt.history end
  return U.card { width = WIDTH, padding = 12, gap = 12,
    U.header("Notifications", function()
        local n = total()
        return nt.dnd and "Do not disturb is on" or n == 0 and "Nothing new" or n .. (n == 1 and " notification" or " notifications")
      end, false,
      U.round(function() return nt.dnd and "bell-off" or "bell" end, function() nt.dnd = not nt.dnd end, "Do not disturb", function() return nt.dnd end),
      U.round("clear-all", function() nt:clear() end, "Clear all")),
    y.scroll { max_height = 460, gap = 8, children = function()
      local r = {}
      for i, g in ipairs(groups()) do r[i] = card(g) end
      if #r == 0 then
        r[1] = y.column { height = 190, justify = "center", align = "center", gap = 10,
          U.icon(function() return nt.dnd and "bell-off" or "bell-empty" end, 38, T.outline_variant), y.text { text = "You're all caught up", fg = T.on_surface_variant } }
      end
      return r
    end } }
end })
return center
