--!nonstrict
-- One rounded-rect outline covering the whole output. The side the bar sits on
-- is pushed under the bar, so the bar itself becomes that edge of the frame.

if not noctalia.getConfig("show_frame") then
  noctalia.layer.hide("frame")
  return
end

local t = noctalia.getConfig("thickness")
local r = noctalia.getConfig("radius")
local color = noctalia.getConfig("color")

local function barInset(side)
  local order = noctalia.getSetting("bar.order") or {}
  for _, name in ipairs(order) do
    if noctalia.getSetting("bar." .. name .. ".position") == side then
      local thick = noctalia.getSetting("bar." .. name .. ".thickness") or 0
      return math.max(0, thick / (noctalia.getSetting("accessibility.ui_scale") or 1) - t)
    end
  end
  return 0
end

-- The root does not stretch on its own, so size it to this instance's output.
local w, h = 0, 0
local name = layer.outputName()
for _, o in ipairs(noctalia.outputs()) do
  if o.name == name or w == 0 then
    -- ui.* sizes are multiplied by the shell's ui_scale, so undo it here.
    local s = (o.scale or 1) * (noctalia.getSetting("accessibility.ui_scale") or 1)
    w, h = math.floor(o.width / s), math.floor(o.height / s)
  end
end

layer.render(ui.row({ width = w, height = h, align = "stretch" }, {
  ui.spacer({ width = barInset("left"), flexGrow = 0 }),
  ui.column({ flexGrow = 1, align = "stretch" }, {
    ui.spacer({ height = barInset("top"), flexGrow = 0 }),
    ui.box({
      flexGrow    = 1,
      fill        = "#00000000",
      border      = color,
      borderWidth = t,
      radius      = r + t,
    }),
    ui.spacer({ height = barInset("bottom"), flexGrow = 0 }),
  }),
  ui.spacer({ width = barInset("right"), flexGrow = 0 }),
}))
