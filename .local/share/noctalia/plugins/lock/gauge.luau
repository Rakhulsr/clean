--!nonstrict
-- One gauge tile: a ring with an icon inside and the value underneath.
-- The `stat` setting picks cpu, temp, ram or gpu.

local style = require("./style.luau")

local W, H = 174, 175
local RING, GLYPH = 100, 34

local STATS = {
  cpu = { glyph = "gauge", unit = "%", read = function(s) return s.cpu.usagePercent end },
  temp = { glyph = "flame", unit = "°C", read = function(s) return s.cpu.tempC end },
  ram = { glyph = "cpu", unit = "%", read = function(s) return s.ram.usagePercent end },
  gpu = { glyph = "device-desktop", unit = "%", read = function(s) return s.gpu.usagePercent end },
}
local stat = STATS[noctalia.getConfig("stat")] or STATS.cpu
if stat == STATS.gpu then noctalia.setGpuMonitoring(true) end

function update()
  desktopWidget.setWantsSecondTicks(true)
  local s = noctalia.systemStats()
  local v = s and stat.read(s) -- nil when the sensor is missing
  desktopWidget.render(ui.column({
    width = W, height = H, align = "center", justify = "center",
    radius = style.card.radius, fill = style.card.fill,
    border = style.card.border, borderWidth = style.card.borderWidth,
  }, {
    ui.ring({
      width = RING, height = RING, thickness = 7,
      progress = v and math.clamp(v / 100, 0, 1) or 0,
      fill = "primary", track = "on_surface/0.12",
    }),
    -- No stacking container: a zero-height row lets the icon sit over the ring.
    ui.row({ height = 0, align = "start" }, {
      ui.glyph({ name = stat.glyph, size = GLYPH, color = "primary", translateY = -(RING + GLYPH) / 2 }),
    }),
    ui.label({
      text = v and string.format("%d%s", math.floor(v + 0.5), stat.unit) or "--",
      fontSize = 22, color = "on_surface", height = 40, baseline = "inkCentered",
    }),
  }))
end

update()
