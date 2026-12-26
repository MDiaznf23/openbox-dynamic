-- pintasan.lua — membaca dan mengubah pintasan keyboard di rc.xml milik openbox (dipakai Settings > Shortcuts).
-- Pintasan tetap tinggal di rc.xml. Yang diubah hanya potongan yang perlu: komentar dan susunan file tetap utuh,
-- dan isi sebelumnya selalu disalin dulu ke rc.xml.bak.
local y = yazna
local FILE = os.getenv("HOME") .. "/.config/openbox/rc.xml"
local M = { FILE = FILE }

local MODS = { { "W", "Super" }, { "C", "Ctrl" }, { "A", "Alt" }, { "S", "Shift" } }
M.MODS = MODS
local ALIAS = { w = "W", super = "W", mod4 = "W", c = "C", control = "C", ctrl = "C", a = "A", alt = "A", mod1 = "A", s = "S", shift = "S" }
local LABEL = { Return = "Enter", Escape = "Esc", Prior = "Page Up", Next = "Page Down", Print = "Print", BackSpace = "Backspace", space = "Space",
  comma = ",", period = ".", slash = "/", minus = "-", equal = "=", semicolon = ";", apostrophe = "'", grave = "`", backslash = "\\", bracketleft = "[", bracketright = "]" }

local function unxml(s) return (s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&amp;", "&")) end
local function xml(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;")) end

-- "W-S-f" atau "super-shift-f" -> { W = true, S = true }, "f". nil kalau bukan satu kombinasi biasa.
function M.split(spec)
  if spec:find("%s") then return end
  local mods, rest = {}, spec
  while true do
    local a, b = rest:match("^([^%-]+)%-(.+)$")
    if not a then break end
    if not ALIAS[a:lower()] then return end
    mods[ALIAS[a:lower()]], rest = true, b
  end
  return mods, rest
end
function M.join(mods, key)
  local s = ""
  for _, m in ipairs(MODS) do if mods[m[1]] then s = s .. m[1] .. "-" end end
  return s .. key
end
-- tulisan untuk tiap tombol: { "Super", "Shift", "F" }
function M.caps(spec)
  local mods, key = M.split(spec)
  if not mods then return { spec } end
  local r = {}
  for _, m in ipairs(MODS) do if mods[m[1]] then r[#r + 1] = m[2] end end
  r[#r + 1] = LABEL[key] or #key == 1 and key:upper() or key:gsub("^XF86", "")
  return r
end
function M.same(a, b)
  local ma, ka = M.split(a)
  local mb, kb = M.split(b)
  return ma and mb and M.join(ma, ka:lower()) == M.join(mb, kb:lower()) or a == b
end

local function word(s) return (s:gsub("(%l)(%u)", "%1 %2"):gsub("^%l", string.upper)) end
local function describe(body)
  local act = body:match('<action%s+name="([^"]+)"') or "?"
  local to = body:match("<to>%s*(.-)%s*</to>") or body:match("<direction>%s*(.-)%s*</direction>") or body:match("<desktop>%s*(%d+)%s*</desktop>")
  if act == "GoToDesktop" then return "Go to workspace " .. (to or "") end
  if act == "SendToDesktop" then return "Move window to workspace " .. (to or "") end
  if act == "DirectionalCycleWindows" then return "Focus window " .. (to or "") end
  if act == "NextWindow" then return body:find("<panels>yes") and "Next window, panels too" or "Next window" end
  if act == "PreviousWindow" then return "Previous window" end
  if act == "Close" then return "Close window" end
  if act == "Lower" then return "Send window to back" end
  if act == "ShowMenu" then return body:find("client%-menu") and "Window menu" or "Openbox menu" end
  return word(act)
end

local function load()
  local f = io.open(FILE, "rb")
  if not f then return end
  local s = f:read("*a")
  f:close()
  return s
end
-- komentar ditutup spasi: posisinya tetap, isinya tidak ikut terbaca
local function mask(s) return (s:gsub("<!%-%-.-%-%->", function(c) return (" "):rep(#c) end)) end

-- daftar pintasan: { key, command (hanya Execute), label, from, to, raw }
local function parse(s)
  local m = mask(s)
  local a, b = m:find("<keyboard>.-</keyboard>")
  local r = {}
  if not a then return r end
  local i = a
  while true do
    local p, q, key = m:find('<keybind%s+key="([^"]*)"[^>]*>', i)
    if not p or p > b then break end
    -- keybind di dalam keybind = rantai tombol, dibiarkan apa adanya
    local depth, e = m:sub(q - 1, q) == "/>" and 0 or 1, q
    local chain = false
    while depth > 0 do
      local o = m:find("<keybind[%s>]", e + 1)
      local c, d = m:find("</keybind>", e + 1, true)
      if not c then return r end
      if o and o < c then depth, e, chain = depth + 1, o, true else depth, e = depth - 1, d end
    end
    local body = m:sub(p, e)
    if not chain then
      local cmd = body:match('<action%s+name="Execute".-<command>%s*(.-)%s*</command>') or body:match('<action%s+name="Execute".-<execute>%s*(.-)%s*</execute>')
      r[#r + 1] = { key = unxml(key), command = cmd and unxml(cmd), label = not cmd and describe(body), from = p, to = e, raw = s:sub(p, e) }
    end
    i = e + 1
  end
  return r
end
function M.list() return parse(load() or "") end

local function save(s, old)
  local b = io.open(FILE .. ".bak", "wb")
  if b then b:write(old); b:close() end
  local f, err = io.open(FILE, "wb")            -- ditulis di tempat, jadi symlink (stow dkk.) tetap symlink
  if not f then return nil, err end
  f:write(s)
  f:close()
  y.exec("openbox --reconfigure")
  return true
end
-- file dibaca ulang tepat sebelum ditulis; item yang sudah berubah di luar tidak ditimpa
local function at(s, item)
  if s and s:sub(item.from, item.to) == item.raw then return item.from, item.to end
end

-- item = nil: pintasan baru. command = nil: hanya tombolnya yang diganti.
function M.set(item, key, command)
  local s = load()
  if not s then return nil, "rc.xml not found" end
  if not item then
    local a = mask(s):find("[ \t]*</keyboard>")
    if not a then return nil, "No <keyboard> section in rc.xml" end
    return save(s:sub(1, a - 1) .. ('    <keybind key="%s">\n      <action name="Execute">\n        <command>%s</command>\n      </action>\n    </keybind>\n')
      :format(xml(key), xml(command)) .. s:sub(a), s)
  end
  local a, b = at(s, item)
  if not a then return nil, "rc.xml was changed, try again" end
  local raw = item.raw:gsub('key="[^"]*"', function() return 'key="' .. xml(key) .. '"' end, 1)
  if command and command ~= item.command then
    raw = raw:gsub("%s*<startupnotify>.-</startupnotify>", "", 1)       -- keterangan milik aplikasi yang lama
      :gsub("<(command)>.-</command>", function() return "<command>" .. xml(command) .. "</command>" end, 1)
      :gsub("<(execute)>.-</execute>", function() return "<command>" .. xml(command) .. "</command>" end, 1)
  end
  return save(s:sub(1, a - 1) .. raw .. s:sub(b + 1), s)
end
function M.remove(item)
  local s = load()
  local a, b = at(s, item)
  if not a then return nil, "rc.xml was changed, try again" end
  while s:sub(a - 1, a - 1):find("[ \t]") do a = a - 1 end
  if s:sub(b + 1, b + 1) == "\n" then b = b + 1 end
  return save(s:sub(1, a - 1) .. s:sub(b + 1), s)
end

return M
