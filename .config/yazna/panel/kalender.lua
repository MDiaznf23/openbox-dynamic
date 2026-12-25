-- kalender.lua — cuaca (open-meteo) dan kalender.
local y = yazna
local T, U, S = require "tema", require "ui", require "pengaturan"

---------------------------------------------------------------- cuaca
-- data terakhir disimpan, jadi langsung tampil walau sedang offline
local c = y.persist("cuaca", { at = 0, temp = false, code = 3, days = {} })
local DESC = { [0] = "Clear", "Mainly Clear", "Partly Cloudy", "Overcast", [45] = "Foggy", [48] = "Foggy", [51] = "Light Drizzle", [53] = "Drizzle",
  [55] = "Dense Drizzle", [56] = "Freezing Drizzle", [57] = "Freezing Drizzle", [61] = "Slight Rain", [63] = "Moderate Rain", [65] = "Heavy Rain",
  [66] = "Freezing Rain", [67] = "Freezing Rain", [71] = "Slight Snow", [73] = "Snow", [75] = "Heavy Snow", [77] = "Snow Grains",
  [80] = "Slight Showers", [81] = "Showers", [82] = "Violent Showers", [85] = "Snow Showers", [86] = "Snow Showers", [95] = "Thunderstorm",
  [96] = "Thunderstorm", [99] = "Thunderstorm" }
local function icon(k)
  return k >= 95 and "weather-storm" or (k >= 71 and k <= 77 or k >= 85) and "weather-snow" or k >= 51 and "weather-rain" or k >= 45 and "weather-fog" or k == 0 and "weather-sunny" or k <= 2 and "weather-partly" or "weather-cloudy"
end
local URL = ("https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s&current=temperature_2m,weather_code"
  .. "&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=5&timezone=auto"):format(S.lat, S.lon)
local place = S.lat .. "," .. S.lon
local function fetch()
  if os.time() - c.at < 1700 and c.place == place then return end
  y.spawn("curl -sf -m 15 " .. U.q(URL), function(out)
    local d = y.json.decode(out)
    if not d or not d.current or not d.daily then return end      -- offline: pakai yang lama
    local days = {}
    for i, date in ipairs(d.daily.time) do
      local Y, M, D = date:match("(%d+)-(%d+)-(%d+)")
      days[i] = { name = os.date("%a", os.time { year = Y, month = M, day = D, hour = 12 }), code = d.daily.weather_code[i] or 3,
        max = d.daily.temperature_2m_max[i] or 0, min = d.daily.temperature_2m_min[i] or 0 }
    end
    c.temp, c.code, c.days, c.place, c.at = d.current.temperature_2m, d.current.weather_code, days, place, os.time()
  end)
end
y.every(1800, fetch)

local function weather()
  return U.card { padding = 16, gap = 10,
    y.row { align = "start",
      y.column { grow = 1, y.text { text = S.kota },
        y.text { text = function() return c.temp and ("%.0f°C"):format(c.temp) or "--" end, size = 30 } },
      y.column { align = "end", padding = { 0, 4, 0, 0 }, U.icon(function() return icon(c.code) end, 26, T.pick(T.on_surface, T.primary)),
        y.text { text = function() return c.temp and DESC[c.code] or "No data" end },
        y.text { text = ("%.2f %.1f"):format(S.lat, S.lon), size = 9, fg = T.on_surface_variant } } },
    y.row { uniform = true, children = function()
      local r = {}
      for i, d in ipairs(c.days) do
        r[i] = y.column { grow = 1, align = "center", gap = 2, tooltip = ("%s, min %.0f°"):format(DESC[d.code] or "?", d.min),
          y.text { text = d.name, size = 11 }, U.icon(icon(d.code), 18), y.text { text = ("%.0f°C"):format(d.max), size = 10 } }
      end
      return r
    end } }
end

---------------------------------------------------------------- kalender
local v = y.state { shift = 0 }
local function calendar()
  local function first() local t = os.date("*t"); return os.time { year = t.year, month = t.month + v.shift, day = 1, hour = 12 } end
  return U.card { padding = 14, gap = 4, on_scroll = function(e) v.shift = v.shift - e.dir end,
    y.row { U.icon_button("chevron-left", 18, function() v.shift = v.shift - 1 end),
      y.row { grow = 1, justify = "center", gap = 7, on_click = function() v.shift = 0 end,
        y.text { text = function() return os.date("%B", first()) end, weight = "bold" },
        y.text { text = function() return os.date("%Y", first()) end, fg = T.on_surface_variant } },
      U.icon_button("chevron-right", 18, function() v.shift = v.shift + 1 end) },
    y.column { children = function()
      local at, today = first(), os.date("*t")
      local f = os.date("*t", at)
      local rows, head = {}, { uniform = true }
      for i, d in ipairs { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" } do
        head[i] = y.text { text = d, size = 11, grow = 1, justify = "center", fg = T.on_surface_variant, padding = { 4, 0 } }
      end
      rows[1] = y.row(head)
      for wk = 0, 5 do
        local r = { uniform = true, height = 34 }
        for i = 1, 7 do
          local d = os.date("*t", at + (wk * 7 + i - f.wday) * 86400)
          local inside, now = d.month == f.month, d.day == today.day and d.month == today.month and d.year == today.year
          r[i] = y.row { grow = 1, height = 32, radius = 16, justify = "center", bg = now and T.primary_container or "#00000000",
            y.text { text = d.day, weight = now and "bold" or "normal",
              fg = now and T.on_primary_container or inside and T.on_surface or y.alpha(T.outline_variant, 0.9) } }
        end
        rows[#rows + 1] = y.row(r)
      end
      return rows
    end } }
end

return U.corner("clock", { on_close = function() v.shift = 0 end, build = function()
  fetch()
  return y.column { width = 350, gap = 8, weather(), calendar() }
end })
