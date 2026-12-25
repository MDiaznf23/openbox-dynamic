-- pengaturan.lua — hal-hal yang paling mungkin kamu ubah.
local HOME = os.getenv("HOME")
return {
  kota = "Purwakarta", lat = -6.55694, lon = 107.44333,     -- cuaca (open-meteo)
  wallpaper = HOME .. "/Pictures/Wallpapers",
  foto = CONFIG_DIR .. "/assets/profile.jpg",
  sampul = CONFIG_DIR .. "/assets/default-cover.jpg",      -- saat lagu tidak punya gambar
  ikon = "Tela",
  color_picker = "gpick",
  malam = { suhu = 3400, terang = 0.9 },                   -- night mode (redshift)
  kunci_otomatis = 0,                                      -- menit; 0 = mati
}
