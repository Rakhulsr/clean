--!nonstrict
-- Wallpaper picker: one row of thumbnails that loops. The arrows (buttons or
-- the Left/Right keys) move the cursor; past either end the row wraps around.
-- Click a thumbnail or press Enter to apply. thumbs.sh lists the folder and
-- makes the thumbnails off the script VM, so opening stays cheap.

local PANEL_W = 1180
local walls = {} -- { { path, thumb, name } }
local current = nil -- applied wallpaper path
local cursor = 1 -- index into `shown`
local first = 1 -- index into `shown` of the leftmost visible card
local loading = true
local query = ""
local shown = {}

local function visibleCount()
  return math.min(noctalia.getConfig("columns") or 4, #shown)
end

local function filter()
  local q = query:lower()
  shown = {}
  for _, w in ipairs(walls) do
    if q == "" or w.name:lower():find(q, 1, true) then table.insert(shown, w) end
  end
  if cursor > #shown then cursor = math.max(1, #shown) end
  if first > #shown then first = 1 end
end

-- Keep the cursor inside the visible window, scrolling (with wrap) if needed.
-- step > 0: the cursor moved right, so it becomes the last visible card;
-- otherwise it becomes the first.
local function follow(step)
  local n, v = #shown, visibleCount()
  if n == 0 or v >= n then
    first = 1
    return
  end
  if (cursor - first) % n >= v then
    first = (step or 0) > 0 and ((cursor - v) % n + 1) or cursor
  end
end

local function card(w, index, cardW, thumbH)
  local isCurrent = w.path == current
  local isCursor = index == cursor
  return ui.column({ key = w.path, gap = 8, width = cardW, align = "center" }, {
    ui.column({
      padding = 3,
      radius = 18,
      fill = isCurrent and "primary" or (isCursor and "on_surface/0.55" or "outline_variant/0.25"),
    }, {
      ui.image({
        path = w.thumb, width = cardW - 6, height = thumbH, radius = 15, fit = "cover",
        tooltip = w.name,
        onClick = function() apply(index) end,
      }),
    }),
    ui.row({ align = "center", gap = 6 }, {
      ui.glyph({
        name = isCurrent and "circle-check-filled" or "photo",
        size = 13, color = isCurrent and "primary" or "on_surface_variant",
      }),
      ui.label({
        text = w.name, fontSize = 11, maxLines = 1, maxWidth = cardW - 30,
        color = (isCurrent or isCursor) and "on_surface" or "on_surface_variant",
        fontWeight = isCurrent and "bold" or "normal",
      }),
    }),
  })
end

local function render()
  local n, v = #shown, visibleCount()
  local looping = n > v

  local body
  if loading then
    body = ui.row({ flexGrow = 1, align = "center", justify = "center", gap = 10 }, {
      ui.glyph({ name = "loader-2", size = 22, color = "on_surface_variant" }),
      ui.label({ text = "Making thumbnails…", fontSize = 12, color = "on_surface_variant" }),
    })
  elseif n == 0 then
    body = ui.row({ flexGrow = 1, align = "center", justify = "center", gap = 10 }, {
      ui.glyph({ name = "photo-off", size = 24, color = "on_surface_variant" }),
      ui.label({
        text = #walls == 0 and ("No images in " .. (noctalia.wallpaperDirectory() or "the wallpaper folder"))
          or ("No wallpaper matches “" .. query .. "”"),
        fontSize = 13, color = "on_surface_variant",
      }),
    })
  else
    -- Panel width minus the host inset, our padding, the two arrow buttons and
    -- the gaps; 8 px slack for rounding.
    local columns = noctalia.getConfig("columns") or 4
    local cardW = math.floor((PANEL_W - 52 - 2 * 44 - 14 * (columns + 1) - 8) / columns)
    local thumbH = math.floor((cardW - 6) * 9 / 16)
    local cards = {}
    for k = 0, v - 1 do
      local index = (first - 1 + k) % n + 1
      table.insert(cards, card(shown[index], index, cardW, thumbH))
    end
    body = ui.row({ flexGrow = 1, align = "center", justify = "center", gap = 14 }, {
      ui.button({
        glyph = "chevron-left", variant = "ghost", controlSize = "lg",
        enabled = looping, tooltip = "Previous", onClick = "onPrev",
      }),
      ui.row({ gap = 14, align = "start" }, cards),
      ui.button({
        glyph = "chevron-right", variant = "ghost", controlSize = "lg",
        enabled = looping, tooltip = "Next", onClick = "onNext",
      }),
    })
  end

  panel.render(ui.column({ flexGrow = 1, padding = 6, gap = 14, align = "stretch" }, {
    ui.row({ align = "center", gap = 12 }, {
      ui.row({ fill = "primary/0.18", radius = 12, padding = 8 }, {
        ui.glyph({ name = "photo", size = 18, color = "primary" }),
      }),
      ui.label({ text = "Wallpapers", fontSize = 17, fontWeight = "bold", color = "on_surface" }),
      ui.label({
        text = n > 0 and (tostring(cursor) .. " / " .. tostring(n)) or "",
        fontSize = 12, fontFamily = "JetBrainsMono Nerd Font", color = "on_surface_variant",
      }),
      ui.label({
        text = "←  →  browse  ·  Enter applies  ·  Esc closes",
        fontSize = 11, color = "on_surface_variant/0.8", flexGrow = 1,
      }),
      ui.input({ placeholder = "Search", width = 200, onChange = "onSearch" }),
      ui.button({ glyph = "arrows-shuffle", variant = "ghost", tooltip = "Random wallpaper", onClick = "onShuffle" }),
      ui.button({ glyph = "folder-open", variant = "ghost", tooltip = "Open the folder", onClick = "onOpenFolder" }),
      ui.button({ glyph = "close", variant = "ghost", onClick = "onCloseClicked" }),
    }),
    body,
  }))
end

function apply(index)
  local w = shown[index]
  if not w then return end
  cursor = index
  current = w.path
  noctalia.setWallpaper(w.path)
  follow()
  render()
end

local function move(step)
  if #shown == 0 then return end
  cursor = (cursor - 1 + step) % #shown + 1
  follow(step)
  render()
end

local function load()
  local dir = noctalia.wallpaperDirectory()
  if not dir then
    walls, loading = {}, false
    filter()
    render()
    return
  end
  local cache = (noctalia.pluginDataDir() or "/tmp") .. "/thumbs"
  noctalia.runAsync({ noctalia.pluginDir() .. "/thumbs.sh", dir, cache }, function(result)
    walls, loading = {}, false
    for line in result.stdout:gmatch("[^\n]+") do
      local kind, a, b = line:match("^(%u+)\t([^\t]*)\t?(.*)$")
      if kind == "CUR" then
        current = a
      elseif kind == "IMG" then
        local name = a:match("([^/]+)$"):gsub("%.%w+$", "")
        table.insert(walls, { path = a, thumb = b, name = name })
      end
    end
    filter()
    -- Open on the applied wallpaper, shown second so its left neighbour peeks.
    cursor = 1
    for i, w in ipairs(shown) do
      if w.path == current then cursor = i end
    end
    first = #shown > visibleCount() and ((cursor - 2) % #shown + 1) or 1
    render()
  end)
end

function onPrev() move(-1) end
function onNext() move(1) end

function onKey(chord, pressed)
  if pressed == false or pressed == "false" then return end
  if chord == "left" then
    move(-1)
  elseif chord == "right" then
    move(1)
  elseif chord == "return" then
    apply(cursor)
  end
end

function onSearch(text)
  query = text or ""
  filter()
  cursor, first = 1, 1
  render()
end

function onShuffle()
  if #shown == 0 then return end
  local index = math.random(#shown)
  if #shown > 1 then
    while shown[index].path == current do index = math.random(#shown) end
  end
  apply(index)
end

function onOpenFolder()
  local dir = noctalia.wallpaperDirectory()
  if dir then noctalia.runAsync({ "xdg-open", dir }) end
  panel.close()
end

function onCloseClicked()
  panel.close()
end

function onOpen(_context)
  query = ""
  loading = #walls == 0
  filter()
  render()
  load()
end

function onConfigChanged()
  filter()
  follow()
  render()
end
