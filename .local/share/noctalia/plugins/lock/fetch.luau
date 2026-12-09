--!nonstrict
-- noctaliafetch card: the OS logo recoloured with the theme's primary colour,
-- KEY : value lines and a row of palette dots.

local style = require("./style.luau")

local W, H = 364, 279
local DOTS = {
  "primary", "secondary", "tertiary",
  "on_primary_container", "on_secondary_container", "on_tertiary_container", "error",
}
-- The logo's own greys and white stay; every other colour becomes primary.
local KEEP = { ["#ffffff"] = true, ["#020202"] = true, ["#000000"] = true }

-- A recoloured copy in the plugin's data folder, one file per colour.
local function tintedLogo()
  local src = noctalia.getConfig("logo")
  local hex = noctalia.getColor("primary")
  local svg = hex and src:match("%.svg$") and noctalia.readFile(src)
  local dir = svg and noctalia.pluginDataDir()
  if not dir then return src end
  local out = dir .. "/logo-" .. hex:sub(2):lower() .. ".svg"
  svg = svg:gsub("#%x%x%x%x%x%x", function(c)
    return KEEP[c:lower()] and c or hex
  end)
  return noctalia.writeFile(out, svg) and out or src
end

local logo = tintedLogo()

local function line(entry)
  local key, value = entry:match("^([^:]+):(.*)$")
  return ui.row({ gap = 0 }, {
    ui.label({ text = string.format("%-6s", key or entry), fontFamily = style.mono, fontSize = 15, color = "primary" }),
    ui.label({ text = " : " .. (value or ""), fontFamily = style.mono, fontSize = 15, color = "on_surface" }),
  })
end

function update()
  local lines = {}
  for _, entry in ipairs(noctalia.getConfig("lines") or {}) do
    table.insert(lines, line(entry))
  end
  local dots = {}
  for _, role in ipairs(DOTS) do
    table.insert(dots, ui.box({ width = 26, height = 26, radius = 13, fill = role }))
  end

  desktopWidget.render(ui.column({
    width = W, height = H, padding = 18, gap = 0, justify = "space_between",
    radius = style.card.radius, fill = style.card.fill,
    border = style.card.border, borderWidth = style.card.borderWidth,
  }, {
    ui.row({ gap = 10, align = "center" }, {
      ui.row({ width = 22, height = 22, radius = 6, fill = "on_surface/0.08", align = "center", justify = "center" }, {
        ui.glyph({ name = "chevron-right", size = 14, color = "primary" }),
      }),
      ui.label({ text = "noctaliafetch.sh", fontFamily = style.mono, fontSize = 15, color = "on_surface" }),
    }),
    ui.row({ gap = 26, align = "center", paddingH = 12 }, {
      ui.image({ path = logo, width = 112, height = 112, fit = "contain" }),
      ui.column({ gap = 8 }, lines),
    }),
    ui.row({ gap = 0, justify = "space_between", paddingH = 28 }, dots),
  }))
end

update()
