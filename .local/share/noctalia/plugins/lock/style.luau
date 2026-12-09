--!nonstrict
-- Shared look for the lock screen cards: one monospace font and one card style.

local mono = noctalia.loadFont("/usr/share/fonts/TTF/JetBrainsMonoNerdFont-Regular.ttf")

return {
  mono = mono, -- nil if the font is missing; labels then use the shell font
  card = {
    radius = 16,
    fill = "surface_container_high/0.3",
    border = "on_surface/0.12", -- a light glass edge
    borderWidth = 1,
  },
}
