-- tema.lua — warna Material 3 dari m3wal (~/.cache/m3-colors/colors.json).
-- T.primary, T.surface_container_low, T.on_secondary_fixed, ... ; T.dark = mode gelap?
-- T.pick(gelap, terang) memilih warna sesuai mode, seperti pasangan *-dark.scss / *-light.scss dulu.
local y = yazna
local FILE = os.getenv("HOME") .. "/.cache/m3-colors/colors.json"

-- dipakai sampai m3wal pertama kali dijalankan
local T = {
  primary = "#b8c7e4", on_primary = "#223148", primary_container = "#4d5c75", on_primary_container = "#c5d4f2",
  primary_fixed = "#d5e3ff", primary_fixed_dim = "#b8c7e4", on_primary_fixed = "#0b1c32", on_primary_fixed_variant = "#38475f",
  secondary = "#c1c6d3", on_secondary = "#2b313a", secondary_container = "#444954", on_secondary_container = "#b3b8c5",
  secondary_fixed = "#dee2f0", secondary_fixed_dim = "#c1c6d3", on_secondary_fixed = "#161c25", on_secondary_fixed_variant = "#414751",
  tertiary = "#ecbd9b", on_tertiary = "#462a11", tertiary_container = "#775438", on_tertiary_container = "#facba7",
  error = "#ffb4ab", on_error = "#690005", error_container = "#93000a", on_error_container = "#ffdad6",
  surface = "#131315", on_surface = "#e4e2e4", surface_variant = "#44474d", on_surface_variant = "#c5c6cd",
  surface_dim = "#131315", surface_bright = "#39393b", surface_container_lowest = "#0d0e10", surface_container_low = "#1b1b1d",
  surface_container = "#1f1f21", surface_container_high = "#292a2c", surface_container_highest = "#343536",
  outline = "#8e9097", outline_variant = "#44474d", inverse_primary = "#505f78",
}
local mode = "dark"

local raw = y.read(FILE)
local data = raw and y.json.decode(raw)
if data and data.colors then
  mode = data.mode or mode
  for k, v in pairs(data.colors) do
    -- m3onPrimaryFixed -> on_primary_fixed
    local n = k:match("^m3(.+)")
    if n and type(v) == "string" and v:match("^#%x+$") then
      T[n:gsub("(%u)", "_%1"):gsub("^_", ""):lower()] = v
    end
  end
end

T.dark = mode ~= "light"
function T.pick(d, l) if T.dark then return d end return l end
T.font = "JetBrainsMono Nerd Font,JetBrains Mono Nerd Font,monospace"

-- m3wal selesai -> muat ulang, hanya bila isinya benar-benar berubah
function T.follow()
  y.watch(FILE, function()
    local now = y.read(FILE)
    if now and now ~= raw and y.json.decode(now) then y.reload() end
  end)
end

return T
