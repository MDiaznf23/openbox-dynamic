-- launcher.lua — pengganti rofi drun (Super+d).   yazna msg launcher
local y = yazna
local T, U = require "tema", require "ui"
local ROWS = 6
local f = y.state { list = {}, sel = 1, top = 1 }
local pop

local function query(q) f.list, f.sel, f.top = y.search(q), 1, 1 end
local function move(d)
  local n = #f.list
  if n == 0 then return end
  f.sel = (f.sel - 1 + d) % n + 1
  if f.sel < f.top then f.top = f.sel elseif f.sel >= f.top + ROWS then f.top = f.sel - ROWS + 1 end
end
local function start(i) local a = f.list[i]; pop:close(); if a then y.launch(a) end end
local MOVE = { Down = 1, Up = -1, Next = ROWS, Prior = -ROWS, Tab = 1, ISO_Left_Tab = -1 }

pop = y.popup { anchor = "center",
  on_key = function(e) local d = MOVE[e.key]; if d then move(d); return true end end,
  build = function()
    query("")
    return y.column { width = 400, height = 368, radius = 12, bg = T.surface, border = T.primary, border_width = 2, clip = true,
      on_scroll = function(e) move(-e.dir) end,
      y.row { padding = { 14, 16 }, gap = 10, bg = T.primary_container,
        U.icon("search", 20, T.on_primary_container),
        y.input { grow = 1, placeholder = "Search...", size = 14, fg = T.on_primary_container, placeholder_fg = y.alpha(T.on_primary_container, 0.6),
          on_change = query, on_submit = function() start(f.sel) end } },
      y.column { padding = 10, gap = 4, children = function()
        local r = {}
        for i = f.top, math.min(#f.list, f.top + ROWS - 1) do
          local a = f.list[i]
          r[#r + 1] = y.row { height = 47, radius = 8, padding = { 0, 10 }, gap = 12, on_click = function() start(i) end,
            bg = function() return f.sel == i and T.primary or "#00000000" end,
            hover = { bg = function() return f.sel == i and T.primary or T.surface_container_high end },
            y.icon(y.icon_path(a.icon, 32) and a.icon or "application-x-executable", 32),
            y.text { text = a.name, size = 13, grow = 1, fg = function() return f.sel == i and T.on_primary or T.on_surface end } }
        end
        if #r == 0 then r[1] = y.text { text = "Nothing found", fg = T.on_surface_variant, padding = 12 } end
        return r
      end } }
  end }
y.on("launcher", function() pop:toggle() end)
return pop
