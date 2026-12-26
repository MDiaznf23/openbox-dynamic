-- config.lua — Yazna untuk openbox-dynamic. Menggantikan Eww, Dunst, Rofi, dan betterlockscreen.
--
--   pengaturan.lua  kota, folder wallpaper, foto, ...     <- mulai dari sini
--   tema.lua        warna dari m3wal                       jaringan.lua  WiFi & Bluetooth
--   ui.lua          potongan tampilan bersama              bar.lua       bar
--   taskbar.lua     daftar window                          tata.lua      gaya dan susunan bar
--   panel/*.lua     tiap popup                             pintasan.lua  pintasan keyboard di rc.xml
--   lock.lua        layar kunci
--
-- Simpan file mana pun: Yazna memuat ulang sendiri.
local y = yazna
local T, S = require "tema", require "pengaturan"

y.config { font = T.font, size = 12, fg = T.on_surface, icon_theme = S.ikon }
function y.tooltip_style(text)
  return y.box { bg = T.surface_container_highest, border = T.outline_variant, radius = 6, padding = { 5, 9 }, y.text { text = text, size = 11, fg = T.on_surface } }
end

T.follow()
require "bar"
require "panel.launcher"
require "panel.wallpaper"
require "panel.osd"
require "panel.daya"
require "panel.settings"
if S.kunci_otomatis > 0 then y.on_idle(S.kunci_otomatis * 60, function() y.lock_now() end) end
