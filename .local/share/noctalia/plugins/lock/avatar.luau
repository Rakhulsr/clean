--!nonstrict
-- Round profile picture with a ring in the theme's primary colour.

local SIZE = 184

function update()
  desktopWidget.render(ui.image({
    path = noctalia.getConfig("path"),
    width = SIZE, height = SIZE, radius = SIZE / 2, fit = "cover",
    border = "primary", borderWidth = 3,
  }))
end

update()
