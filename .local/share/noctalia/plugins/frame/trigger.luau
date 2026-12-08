--!nonstrict
-- Caelestia-like dashboard: rest the pointer on the top edge (centre) for a
-- moment and the Control Center drops down. The dwell stops a pointer flung
-- at the browser tabs from opening it by accident.

local ui_scale = noctalia.getSetting("accessibility.ui_scale") or 1
local w = noctalia.getConfig("trigger_width")
local t = noctalia.getConfig("thickness")
local delay = noctalia.getConfig("trigger_delay_ms")

-- With a top bar the strip is a 3px line on the very top edge (above the
-- bar's widgets, so they stay clickable) and the dashboard hangs below the
-- bar; otherwise it covers the top frame edge.
local bar = 0
for _, name in ipairs(noctalia.getSetting("bar.order") or {}) do
  if noctalia.getSetting("bar." .. name .. ".position") == "top" then
    bar = math.floor((noctalia.getSetting("bar." .. name .. ".thickness") or 0) * ui_scale)
  end
end
if bar > 0 then t = 3 end

noctalia.layer.configure("dashboard_trigger", { width = w, height = t })

local waited = -1 -- < 0: pointer not on the strip

-- Size the three leave-catchers around the dashboard (top centre, floating,
-- offset 0) and show them. Layer sizes are compositor px, not ui_scale px.
function armCatchers()
  local ow, oh = 1920, 1080
  for _, o in ipairs(noctalia.outputs()) do
    if o.focused or ow == 1920 then
      local s = o.scale or 1
      ow, oh = math.floor(o.width / s), math.floor(o.height / s)
    end
  end
  local pw = noctalia.getConfig("dashboard_width")
  local ph = noctalia.getConfig("dashboard_height") + bar
  local m = noctalia.getConfig("leave_margin")
  local side = math.max(1, math.floor((ow - pw) / 2) - m)
  noctalia.layer.configure("catch_left", { width = side })
  noctalia.layer.configure("catch_right", { width = side })
  noctalia.layer.configure("catch_bottom", { height = math.max(1, oh - ph - m) })
  -- Show after the panel's own click shield is mapped so the strips sit above it.
  for _, id in ipairs({ "catch_left", "catch_right", "catch_bottom" }) do
    noctalia.layer.show(id)
  end
end

function onEdgeHover(state, _key)
  if state == "true" then
    waited = 0
    layer.setNeedsFrameTick(true)
  else
    waited = -1
    layer.setNeedsFrameTick(false)
  end
end

function onFrameTick(deltaMs)
  if waited < 0 then return end
  waited += tonumber(deltaMs) or 0
  if waited >= delay then
    waited = -1
    layer.setNeedsFrameTick(false)
    noctalia.runAsync({ "noctalia", "msg", "panel-open", "control-center" }, function(_)
      armCatchers()
    end)
  end
end

layer.render(ui.box({
  width   = w / ui_scale,
  height  = t / ui_scale,
  fill    = "#00000000",
  onHover = "onEdgeHover",
}))
