-- daya.lua — pengganti powermenu rofi. Tombol yang berbahaya harus ditekan dua kali.   yazna msg power
local y = yazna
local T, U = require "tema", require "ui"
local s = y.state { sel = 1, armed = 0 }
local pop

local ITEMS = {
  { "Lock", "lock", function() y.lock_now() end },
  { "Suspend", "suspend", function() y.lock_now("systemctl suspend") end },
  { "Logout", "logout", function() y.exec("openbox --exit") end, true },
  { "Hibernate", "hibernate", function() y.lock_now("systemctl hibernate") end, true },
  { "Reboot", "reboot", function() y.exec("systemctl reboot") end, true },
  { "Shutdown", "power", function() y.exec("systemctl poweroff") end, true },
}
local function press(i)
  s.sel = i
  if ITEMS[i][4] and s.armed ~= i then s.armed = i; return end
  pop:close()
  ITEMS[i][3]()
end

local function uptime()
  local t = tonumber((y.read("/proc/uptime") or "0"):match("^%d+"))
  return ("Uptime %d h %02d m"):format(t / 3600, t / 60 % 60)
end

pop = y.popup { anchor = "center",
  on_key = function(e)
    local d = (e.key == "Right" or e.key == "Tab") and 1 or (e.key == "Left" or e.key == "ISO_Left_Tab") and -1
    if d then s.sel, s.armed = (s.sel - 1 + d) % #ITEMS + 1, 0; return true end
    if e.key == "Return" or e.key == "KP_Enter" then press(s.sel); return true end
  end,
  build = function()
    s.sel, s.armed = 1, 0
    local r = { gap = 12 }
    for i, it in ipairs(ITEMS) do
      r[i] = y.column { width = 92, height = 96, radius = 12, justify = "center", align = "center", gap = 8, transition = 140,
        bg = function() return s.armed == i and T.error_container or s.sel == i and T.primary_container or T.surface_container_high end,
        on_enter = function() if s.sel ~= i then s.sel, s.armed = i, 0 end end, on_click = function() press(i) end,
        U.icon(it[2], 34, function() return s.armed == i and T.on_error_container or s.sel == i and T.on_primary_container or T.on_surface end),
        y.text { size = 11, text = function() return s.armed == i and "Sure?" or it[1] end,
          fg = function() return s.armed == i and T.on_error_container or s.sel == i and T.on_primary_container or T.on_surface_variant end } }
    end
    return U.card { padding = 20, gap = 14, align = "center",
      y.text { text = (os.getenv("USER") or "") .. "   " .. uptime(), size = 12, fg = T.on_surface_variant }, y.row(r) }
  end }
y.on("power", function() pop:toggle() end)
return pop
