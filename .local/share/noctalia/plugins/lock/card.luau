--!nonstrict
-- A rounded translucent panel with an optional monospace heading in the
-- top-left corner. Built-in widgets are placed on top of it in the layout.

local style = require("./style.luau")

function update()
  local frame = noctalia.getConfig("frame")
  local title = noctalia.getConfig("title") or ""
  desktopWidget.render(ui.column({
    width = noctalia.getConfig("width"),
    height = noctalia.getConfig("height"),
    padding = 18,
    radius = frame and 24 or style.card.radius,
    fill = frame and "surface/0.15" or style.card.fill,
    border = frame and "on_surface/0.08" or style.card.border,
    borderWidth = 1,
  }, {
    ui.label({
      text = title, visible = title ~= "",
      fontFamily = style.mono, fontSize = 14, color = "on_surface/0.85",
    }),
  }))
end

update()
