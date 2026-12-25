-- wallpaper.lua — pilih wallpaper, lalu semua warna ikut berganti (Super+Shift+b).   yazna msg wallpaper
local y = yazna
local T, U, S = require "tema", require "ui", require "pengaturan"
local COLS, W, H = 4, 200, 130
local CACHE = os.getenv("HOME") .. "/.cache/yazna/thumbs/"
local s = y.state { list = {}, sel = 1, ready = {} }
local cards, pop, making = {}, nil, false

local function thumb(name) return CACHE .. name .. ".jpg" end
-- Gambar kecil dibuat sekali, satu per satu di latar belakang, dan muncul begitu jadi.
local function make(list)
  if making then return end
  making = true
  y.run(function()
    y.spawn("mkdir -p " .. U.q(CACHE))
    for _, n in ipairs(list) do
      local src, dst = S.wallpaper .. "/" .. n, thumb(n)
      y.spawn(("[ %s -nt %s ] || { command -v magick >/dev/null && M=magick || M=convert; nice $M %s'[0]' -thumbnail %dx%d^ -gravity center -extent %dx%d -quality 85 %s; }")
        :format(U.q(dst), U.q(src), U.q(src), W, H, W, H, U.q(dst)))
      local r = {}
      for k in pairs(s.ready) do r[k] = true end
      r[n] = true
      s.ready = r
    end
    making = false
  end)
end

local function apply(i)
  local n = s.list[i]
  pop:close()
  if n then y.exec(T.engine .. " " .. U.q(S.wallpaper .. "/" .. n)) end
end

pop = y.popup { anchor = "center",
  on_key = function(e)
    local d = ({ Right = 1, Left = -1, Down = COLS, Up = -COLS, Tab = 1 })[e.key]
    if d and #s.list > 0 then
      s.sel = math.max(1, math.min(#s.list, s.sel + d))
      if cards[s.sel] then cards[s.sel]:reveal() end
      return true
    end
    if e.key == "Return" then apply(s.sel); return true end
  end,
  build = function()
    local list = {}
    local files = y.files(S.wallpaper) or {}
    for _, n in ipairs(files) do if n:lower():match("%.jpe?g$") or n:lower():match("%.png$") then list[#list + 1] = n end end
    table.sort(list)
    s.list, s.sel, cards = list, 1, {}
    make(list)
    local g = { columns = COLS, gap = 10 }
    for i, n in ipairs(list) do
      g[i] = y.stack { width = W, height = H, radius = 10, clip = true, bg = T.surface_container_high, border_width = 3, transition = 120,
        border = function() return s.sel == i and T.primary or "#00000000" end, ref = function(c) cards[i] = c end,
        tooltip = n, on_enter = function() s.sel = i end, on_click = function() apply(i) end,
        y.image { width = W, height = H, fit = "cover", radius = 10, src = function() return s.ready[n] and thumb(n) or nil end } }
    end
    return U.card { padding = 16, gap = 12,
      U.header("Wallpaper", #list .. " images"),
      #list > 0 and y.scroll { max_height = 420, y.grid(g) } or y.text { text = "No images in " .. S.wallpaper, fg = T.on_surface_variant } }
  end }
y.on("wallpaper", function() pop:toggle() end)
return pop
