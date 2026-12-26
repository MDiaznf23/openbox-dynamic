-- panel/pintasan.lua — isi tab Shortcuts di jendela Settings, dan kotak untuk mengubahnya.
local y = yazna
local T, U, K = require "tema", require "ui", require "pintasan"
local rev = y.state { n = 0 }
y.watch(K.FILE, function() rev.n = rev.n + 1 end)             -- juga kalau rc.xml diedit dari luar

-- panel milik desktop ini, bisa dipilih seperti aplikasi
local SHOT = [[scrot -s 'screenshot_%Y%m%d_%H%M%S.png' -e 'mkdir -p ~/Pictures/Screenshots && mv $f ~/Pictures/Screenshots && xclip -selection clipboard -t image/png -i ~/Pictures/Screenshots/`ls -1 -t ~/Pictures/Screenshots | head -1`']]
local OWN = {
  { "Launcher", "yazna msg launcher", "search" }, { "Start menu", "yazna msg menu", "cat-all" }, { "Wallpaper picker", "yazna msg wallpaper", "cat-graphics" },
  { "Control center", "yazna msg control", "cat-settings" }, { "Media player", "yazna msg media", "music" }, { "Settings", "yazna msg settings", "cat-settings" },
  { "Power menu", "yazna msg power", "power" }, { "Lock screen", "yazna lock", "lock" }, { "Do not disturb", "yazna msg dnd", "bell-off" },
  { "Screenshot, select an area", SHOT, "eyedropper" } }
-- tombol yang sudah dipegang Yazna (osd.lua)
local MEDIA = { XF86AudioRaiseVolume = 1, XF86AudioLowerVolume = 1, XF86AudioMute = 1, XF86MonBrightnessUp = 1, XF86MonBrightnessDown = 1,
  XF86AudioPlay = 1, XF86AudioNext = 1, XF86AudioPrev = 1 }

local function clean(app)                                      -- Exec di file .desktop -> perintah biasa
  local c = app.exec:gsub("%%%%", "\1"):gsub("%s*%%%a", ""):gsub("\1", "%%")
  return app.terminal and "alacritty -e " .. c or c
end
local function binary(cmd) return (cmd:match("^%s*(%S+)") or ""):match("[^/]*$") end
-- true kalau programnya jelas tidak ada di PATH (perintah yang diawali variabel, ~, dll. tidak ditebak)
local function missing(cmd)
  local b = cmd:match("^%s*(%S+)") or ""
  if not b:match("^[%w_][%w_.+%-]*$") then return false end
  for d in (os.getenv("PATH") or "/usr/bin"):gmatch("[^:]+") do
    local f = io.open(d .. "/" .. b)
    if f then f:close(); return false end
  end
  return not ({ cd = 1, exec = 1, test = 1, export = 1, ["if"] = 1, ["for"] = 1, ["while"] = 1 })[b]
end
-- nama dan ikon untuk sebuah perintah
local function who(cmd)
  for _, o in ipairs(OWN) do if o[2] == cmd then return o[1], o[3], true end end
  for _, a in ipairs(y.apps()) do if clean(a) == cmd then return a.name, a.icon end end
  for _, a in ipairs(y.apps()) do if cmd == binary(cmd) and binary(clean(a)):lower() == cmd:lower() and not a.terminal then return a.name, a.icon end end
  return cmd, "cat-other", true
end
local function picture(icon, own, size)
  if own then return U.icon(icon, size - 4) end
  return y.icon(y.icon_path(icon, size) and icon or "application-x-executable", size)
end
local function cap(text, on)
  return y.row { height = 24, min_width = 24, radius = 7, padding = { 0, 8 }, justify = "center", bg = on and U.active or U.tile_hover,
    y.text { text = text, size = 11, weight = "bold", max_width = 150 } }
end
local function caps(spec)
  local r = { gap = 4 }
  for i, c in ipairs(K.caps(spec)) do r[i] = cap(c) end
  return y.row(r)
end

---------------------------------------------------------------- kotak ubah
local e = y.state { item = false, key = "", mods = {}, cmd = "", list = {}, listen = false, error = "" }
local editor, field
-- tombol yang aman dipakai tanpa Super/Ctrl/Alt
local function alone(k) return k:match("^F%d+$") or k:match("^XF86") or k == "Print" or k == "Pause" or k == "Menu" or k == "Scroll_Lock" end
local function spec() return e.key ~= "" and K.join(e.mods, e.key) or "" end
local function problem()
  local k, m = e.key, e.mods
  if k == "" then return "Click Set key, then press a key", true end
  if not (m.W or m.C or m.A) and not alone(k) then return "Add Super, Ctrl or Alt", true end
  if MEDIA[k] and not next(m) then return "This key already controls volume, brightness or media" end
  for _, b in ipairs(K.list()) do
    if K.same(b.key, spec()) and not (e.item and b.from == e.item.from) then return "Already used by " .. (b.command and (who(b.command)) or b.label), false end
  end
  if (not e.item or e.item.command) and e.cmd:match("^%s*$") then return "Choose an app or type a command", true end
end
local function find(q)
  local r, l = {}, q:lower()
  if l ~= "" then
    for _, o in ipairs(OWN) do if #r < 4 and o[1]:lower():find(l, 1, true) then r[#r + 1] = { o[1], o[2], o[3], true } end end
    for _, a in ipairs(y.search(q)) do if #r < 4 then r[#r + 1] = { a.name, clean(a), a.icon } end end
  end
  e.list = r
end
local function submit()
  if y.untracked(problem) then return end
  local ok, err = K.set(e.item or nil, spec(), (not e.item or e.item.command) and e.cmd or nil)
  if ok then rev.n = rev.n + 1; editor:close() else e.error = err end
end
local function button(text, main, fn, on)
  return y.row { height = 34, radius = 17, padding = { 0, 18 }, justify = "center", transition = 120, on_click = fn, opacity = function() return (not on or on()) and 1 or 0.45 end,
    bg = main and T.primary or U.tile, hover = { bg = main and y.mix(T.primary, T.on_surface, 0.12) or U.tile_hover },
    y.text { text = text, size = 12, weight = "bold", fg = main and T.on_primary or T.on_surface } }
end

editor = y.popup { anchor = "center", on_close = function() e.listen = false end,
  on_key = function(ev)
    if not e.listen then return end
    if ev.key == "Escape" then e.listen = false; return true end
    if ev.key:match("^Shift") or ev.key:match("^Control") or ev.key:match("^Super") or ev.key:match("^Alt") or ev.key:match("^ISO_Level") or ev.key:match("_Lock$") and ev.key ~= "Scroll_Lock" then return true end
    local m = {}
    for k in pairs(e.mods) do m[k] = true end
    if ev.ctrl then m.C = true end
    if ev.alt then m.A = true end
    if ev.shift then m.S = true end
    e.mods, e.key, e.listen = m, ev.key == "ISO_Left_Tab" and "Tab" or #ev.key == 1 and ev.key:lower() or ev.key, false
    return true
  end,
  build = function()
    local item = e.item
    local mods = { gap = 6 }
    for i, m in ipairs(K.MODS) do
      local function on() return e.mods[m[1]] end
      mods[i] = y.row { height = 34, radius = 17, padding = { 0, 14 }, justify = "center", transition = 120,
        bg = function() return on() and U.active or U.tile end, hover = { bg = function() return on() and U.active or U.tile_hover end },
        on_click = function()
          local n = {}
          for k in pairs(e.mods) do n[k] = true end
          n[m[1]] = not n[m[1]] and true or nil
          e.mods = n
        end,
        y.text { text = m[2], size = 12, weight = function() return on() and "bold" or "normal" end } }
    end
    mods[#mods + 1] = y.row { grow = 1, height = 34, radius = 17, justify = "center", border_width = 1.5, bg = U.tile, hover = { bg = U.tile_hover }, transition = 120,
      border = function() return e.listen and T.primary or "#00000000" end, on_click = function() e.listen = not e.listen end,
      y.text { size = 12, weight = "bold", text = function()
        if e.listen then return "Press a key…" end
        if e.key == "" then return "Set key" end
        local c = K.caps(e.key)
        return c[#c]
      end } }
    local box = { width = 460, padding = 20, gap = 14,
      y.column { gap = 2, y.text { text = item and "Edit shortcut" or "New shortcut", size = 16, weight = "bold" },
        y.text { size = 11, fg = T.on_surface_variant, max_width = 420, text = item and not item.command and item.label or "Choose the keys, then what they open" } },
      y.row(mods) }
    if not item or item.command then
      field = y.input { grow = 1, size = 13, text = e.cmd, placeholder = "Search an app or type a command", fg = T.on_surface, placeholder_fg = y.alpha(T.on_surface, 0.5),
        on_click = function() e.listen = false end, on_change = function(t) e.cmd = t; find(t) end, on_submit = submit }
      box[#box + 1] = y.row { height = 40, radius = 12, padding = { 0, 14 }, gap = 10, clip = true, bg = U.tile, U.icon("search", 16), field }
      box[#box + 1] = y.column { gap = 4, height = 4 * 40 + 12, children = function()
        local r = {}
        for i, a in ipairs(e.list) do
          r[i] = y.row { height = 40, radius = 12, padding = { 0, 12 }, gap = 12, transition = 120, bg = "#00000000", hover = { bg = U.tile },
            on_click = function() field:set_text(a[2]); e.list = {} end,
            y.row { width = 24, justify = "center", picture(a[3], a[4], 24) }, y.text { text = a[1], size = 12 },
            y.text { text = a[2], size = 11, fg = T.on_surface_variant, grow = 1 } }
        end
        if #r == 0 and e.cmd ~= "" then
          local name, icon, own = who(e.cmd)
          r[1] = y.row { height = 40, radius = 12, padding = { 0, 12 }, gap = 12, bg = U.active, y.row { width = 24, justify = "center", picture(icon, own, 24) },
            y.text { text = name == e.cmd and "Custom command" or name, size = 12, weight = "bold", grow = 1 },
            missing(e.cmd) and y.text { text = "Not installed", size = 11 } or U.icon("check", 16) }
        end
        return r
      end }
    end
    box[#box + 1] = y.text { size = 11, text = function() return e.error ~= "" and e.error or problem() or " " end,
      fg = function() local text, hint = problem(); return (e.error ~= "" or text and not hint) and T.error or T.on_surface_variant end }
    box[#box + 1] = y.row { gap = 8,
      item and button("Remove", false, function() local ok, err = K.remove(item); if ok then rev.n = rev.n + 1; editor:close() else e.error = err end end) or y.box {},
      y.box { grow = 1 }, button("Cancel", false, function() editor:close() end), button("Save", true, submit, function() return not problem() end) }
    local r = {}
    for k, v in pairs(box) do if type(k) == "string" then r[k] = v end end
    for i = 1, 12 do if box[i] then r[#r + 1] = box[i] end end
    return U.card(r)
  end }
local function edit(item)
  local mods, key = {}, ""
  if item then mods, key = K.split(item.key) end
  e.item, e.mods, e.key, e.cmd, e.list, e.error, e.listen = item or false, mods or {}, key or "", item and item.command or "", {}, "", false
  editor:open()
end

---------------------------------------------------------------- daftar
local function row(b)
  local name, icon, own
  if b.command then name, icon, own = who(b.command) else name, icon, own = b.label, "computer", true end
  return y.row { height = 44, radius = 14, padding = { 0, 12, 0, b.command and 12 or 2 }, gap = 12, transition = 120, bg = U.tile, hover = { bg = U.tile_hover }, tooltip = b.command and name ~= b.command and #b.command < 60 and b.command or nil,
    on_click = function() edit(b) end,
    b.command and y.row { width = 24, justify = "center", picture(icon, own, 24) } or y.box {}, y.text { text = name, size = 12, grow = 1 },
    y.text { text = "Not installed", size = 11, fg = T.error, visible = b.command ~= nil and missing(b.command) }, caps(b.key) }
end
return function()
  local _ = rev.n
  local apps, wm = { gap = 6 }, { gap = 6 }
  for _, b in ipairs(K.list()) do local t = b.command and apps or wm; t[#t + 1] = row(b) end
  local function head(title, note, extra)
    return y.row { gap = 8, y.column { grow = 1, gap = 2, y.text { text = title, size = 13, weight = "bold" }, y.text { text = note, size = 11, fg = T.on_surface_variant } }, extra }
  end
  return y.column { gap = 12, head("Apps and panels", "Click a shortcut to change its keys or the app it opens", button("Add shortcut", true, function() edit() end)), y.column(apps),
    U.line(), head("Windows and workspaces", "Click a shortcut to change its keys"), y.column(wm) }
end
