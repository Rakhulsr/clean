--!nonstrict
-- Invisible strip beside the hover-opened dashboard. The pointer reaching it
-- means it left the dashboard: close the dashboard and take every strip down.
-- The box is larger than any strip; the surface clips it to its own size.

function onCatchHover(state, _key)
  if state ~= "true" then return end
  -- Named, so a panel the user opened since then stays open.
  noctalia.runAsync({ "noctalia", "msg", "panel-close", "control-center" })
  for _, id in ipairs({ "catch_left", "catch_right", "catch_bottom" }) do
    noctalia.layer.hide(id)
  end
end

layer.render(ui.box({
  width   = 8000,
  height  = 8000,
  fill    = "#00000000",
  onHover = "onCatchHover",
}))
