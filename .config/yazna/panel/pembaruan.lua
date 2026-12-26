-- panel/pembaruan.lua — isi tab Updates di jendela Settings. Kerjanya ada di ~/.config/openbox/scripts/update.sh.
local y = yazna
local T, U = require "tema", require "ui"
local HOME = os.getenv("HOME")
local SCRIPT, STATUS = HOME .. "/.config/openbox/scripts/update.sh", HOME .. "/.local/state/openbox-dynamic/status"
local s = y.state { rev = 0 }
local M = { recolor = function() end }             -- diisi settings.lua: warnai ulang kalau template-nya berubah

-- isi berkas status: { state = "available", version = ..., change = { ... } }
local function status()
  local r = { change = {}, kept = {}, replaced = {} }
  for k, v in (y.read(STATUS) or ""):gmatch("(%a+) ([^\n]*)") do if type(r[k]) == "table" then table.insert(r[k], v) else r[k] = v end end
  r.time = tonumber(r.time) or 0
  if (r.state == "checking" or r.state == "updating") and os.time() - r.time > 360 then r.state, r.message = "error", "The last update did not finish. Try again." end
  return r
end
-- dilepas dari Yazna (y.exec): Yazna memuat ulang di tengah pembaruan
local function run(what) y.exec(U.q(SCRIPT) .. " " .. what .. " >/dev/null 2>&1") end
y.on("update-status", function()
  s.rev = s.rev + 1
  local now = status()
  if now.state == "done" and now.recolor then M.recolor() end
end)

local TITLE = { checking = "Checking for updates…", updating = "Updating…", current = "You are up to date", error = "Something went wrong" }
local function button(text, main, fn)
  return y.row { height = 34, radius = 17, padding = { 0, 18 }, justify = "center", transition = 120, on_click = fn,
    bg = main and T.primary or U.tile, hover = { bg = main and y.mix(T.primary, T.on_surface, 0.12) or U.tile_hover },
    y.text { text = text, size = 12, weight = "bold", fg = main and T.on_primary or T.on_surface } }
end
local function list(width, title, items, note)
  local r = { gap = 8, align = "start", y.text { text = title, size = 13, weight = "bold" } }
  for _, t in ipairs(items) do r[#r + 1] = y.row { gap = 10, align = "start", y.text { text = "•", size = 12, fg = T.primary }, y.text { text = t, size = 12, width = width - 20, wrap = true } } end
  if note then r[#r + 1] = y.text { text = note, size = 11, fg = T.on_surface_variant, width = width, wrap = true } end
  return y.column(r)
end

function M.page(width)
  local _ = s.rev
  local now = status()
  local st, busy = now.state, now.state == "checking" or now.state == "updating"
  -- dicek sendiri saat tab dibuka, paling sering tiap 10 menit
  if not busy and st ~= "done" and os.time() - now.time > 600 then st, busy = "checking", true; y.after(0.05, function() run "check" end) end
  local n = tonumber(now.count) or #now.change
  local title = st == "available" and (n == 1 and "1 update available" or n > 1 and n .. " updates available" or "Update available")
    or st == "done" and (now.undone and "Went back to the previous version" or "Updated") or TITLE[st] or "Updates"
  local note = st == "error" and now.message or now.version and "Version " .. now.version or st == "checking" and "The first check can take a little longer" or "Openbox Dynamic"
  local act
  if st == "available" then
    act = button("Update", true, function()
      if now.need then y.exec("alacritty -e sh -c " .. U.q(U.q(SCRIPT) .. " install; echo; printf 'Press Enter to close '; read -r _")) else run "apply" end
    end)
  elseif not busy then act = button("Check again", false, function() run "check" end) end
  local r = { gap = 18,
    y.row { height = 72, radius = 16, padding = { 0, 16 }, gap = 14, bg = U.tile, U.icon(st == "error" and "close" or (st == "current" or st == "done") and "check" or "refresh", 22),
      y.column { grow = 1, gap = 3, y.text { text = title, size = 14, weight = "bold" }, y.text { text = note, size = 11, fg = T.on_surface_variant } }, act } }
  if st == "available" then
    r[#r + 1] = list(width, "What's new", now.change, n > #now.change and "and " .. n - #now.change .. " more" or nil)
    if now.need then r[#r + 1] = list(width, "New packages", { (now.need:gsub("%s+$", "")) }, "A terminal opens to install them first and asks for your password.") end
  elseif st == "done" then
    if now.relogin then r[#r + 1] = y.text { text = "Log out and in again to finish.", size = 12 } end
    if #now.kept > 0 then r[#r + 1] = list(width, "Kept your version", now.kept, "You and the update both changed these files, and they could not be combined.") end
    if #now.replaced > 0 then r[#r + 1] = list(width, "Partly replaced", now.replaced, "You and the update changed the same lines, so the new ones are used. Your copy is in ~/.local/state/openbox-dynamic/last") end
  end
  r[#r + 1] = U.line()
  r[#r + 1] = y.row { gap = 12, y.column { grow = 1, gap = 2, align = "start", y.text { text = "Your settings stay", size = 13, weight = "bold" },
    y.text { text = "Shortcuts, bar layout, colors and files you edited are kept. A backup is made before every update.", size = 11, fg = T.on_surface_variant, width = width - 180, wrap = true } },
    now.undo and not busy and button("Undo last update", false, function() run "undo" end) or nil }
  return y.column(r)
end
return M
