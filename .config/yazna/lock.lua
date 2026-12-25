-- lock.lua — layar kunci dengan warna wallpaper.   yazna lock      pratinjau: yazna -c ~/.config/yazna/lock.lua
local y = yazna
local T = require "tema"
local L = y.lock
y.config { font = T.font, fg = T.on_surface }

y.lock_screen { build = function()
  return y.stack { bg = T.surface,
    y.image { src = "screenshot" }, y.box { bg = y.alpha(T.surface, 0.55) },
    y.column { place = "center", align = "center", gap = 4,
      y.text { text = y.clock("%H:%M"), size = 88, weight = "bold", fg = T.primary },
      y.text { text = y.clock("%A, %d %B"), size = 15 },
      y.box { height = 40 },
      y.row { width = 260, height = 46, radius = 23, justify = "center", gap = 7, transition = 160, border_width = 2,
        bg = function() return L.status == "wrong" and T.error_container or y.alpha(T.surface_container_high, 0.85) end,
        border = function() return L.status == "wrong" and T.error or L.status == "checking" and T.tertiary or L.length > 0 and T.primary or T.outline_variant end,
        children = function()
          if L.length == 0 then return { y.text { text = "Password", fg = T.on_surface_variant } } end
          local r = {}
          for i = 1, math.min(18, L.length) do r[i] = y.box { width = 8, height = 8, radius = 4, bg = T.primary } end
          return r
        end },
      y.text { size = 12, fg = T.on_surface_variant, padding = 6, text = function()
        return L.caps and "Caps Lock is on" or L.status == "checking" and "Checking…" or L.status == "wrong" and "Wrong password"
          or L.fails > 0 and L.fails .. " failed" or " "
      end } } }
end }
