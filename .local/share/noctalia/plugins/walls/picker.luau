--!nonstrict
-- Wallpaper picker: thumbnail grid of the wallpaper folder. thumbs.sh lists the
-- folder and makes the thumbnails off the script VM, so opening stays cheap.

local walls = {} -- { { path, thumb, name } }
local current = nil
local loading = true
local query = ""

local function render()
  local columns = noctalia.getConfig("columns") or 4
  -- 1180 px panel minus the host's ~20 px inset and our 6 px padding per side,
  -- and 14 px gaps: thumbnails share what is left (8 px slack for rounding).
  local cardW = math.floor((1180 - 52 - 8 - 14 * (columns - 1)) / columns)
  local thumbW = cardW - 6
  local thumbH = math.floor(thumbW * 9 / 16)

  local q = query:lower()
  local shown = {}
  for _, w in ipairs(walls) do
    if q == "" or w.name:lower():find(q, 1, true) then table.insert(shown, w) end
  end

  local body
  if loading then
    body = ui.column({ flexGrow = 1, align = "center", justify = "center", gap = 8 }, {
      ui.glyph({ name = "loader-2", size = 28, color = "on_surface_variant" }),
      ui.label({ text = "Making thumbnails…", fontSize = 12, color = "on_surface_variant" }),
    })
  elseif #shown == 0 then
    body = ui.column({ flexGrow = 1, align = "center", justify = "center", gap = 8 }, {
      ui.glyph({ name = "photo-off", size = 32, color = "on_surface_variant" }),
      ui.label({
        text = #walls == 0 and ("No images in " .. (noctalia.wallpaperDirectory() or "the wallpaper folder"))
          or ("No wallpaper matches “" .. query .. "”"),
        fontSize = 13, color = "on_surface_variant",
      }),
    })
  else
    local rows, row = {}, {}
    for i, w in ipairs(shown) do
      local isCurrent = w.path == current
      table.insert(row, ui.column({ key = w.path, gap = 6, width = cardW }, {
        ui.column({
          padding = 3,
          radius = 16,
          fill = isCurrent and "primary" or "outline_variant/0.25",
        }, {
          ui.image({
            path = w.thumb, width = thumbW, height = thumbH, radius = 13, fit = "cover",
            tooltip = w.name,
            onClick = function() pick(w.path) end,
          }),
        }),
        ui.row({ align = "center", gap = 6, paddingH = 4 }, {
          ui.glyph({
            name = isCurrent and "circle-check-filled" or "photo",
            size = 13, color = isCurrent and "primary" or "on_surface_variant",
          }),
          ui.label({
            text = w.name, fontSize = 11, maxLines = 1, maxWidth = cardW - 30,
            color = isCurrent and "primary" or "on_surface_variant",
            fontWeight = isCurrent and "bold" or "normal",
          }),
        }),
      }))
      if #row == columns or i == #shown then
        table.insert(rows, ui.row({ gap = 14 }, row))
        row = {}
      end
    end
    body = ui.scroll({ flexGrow = 1, gap = 16 }, rows)
  end

  local dir = noctalia.wallpaperDirectory() or ""
  local home = noctalia.getenv("HOME") or ""
  local shortDir = (home ~= "" and dir:sub(1, #home) == home) and ("~" .. dir:sub(#home + 1)) or dir
  panel.render(ui.column({ flexGrow = 1, padding = 6, gap = 18, align = "stretch" }, {
    ui.row({ align = "center", gap = 14 }, {
      ui.row({ fill = "primary/0.18", radius = 14, padding = 10 }, {
        ui.glyph({ name = "photo", size = 22, color = "primary" }),
      }),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = "Wallpapers", fontSize = 20, fontWeight = "bold", color = "on_surface" }),
        ui.label({
          text = tostring(#walls) .. " in " .. shortDir .. "  ·  click to apply  ·  Esc closes",
          fontSize = 11, color = "on_surface_variant",
        }),
      }),
      ui.input({ placeholder = "Search", width = 220, focus = true, onChange = "onSearch" }),
      ui.button({ glyph = "arrows-shuffle", variant = "ghost", tooltip = "Random wallpaper", onClick = "onShuffle" }),
      ui.button({ glyph = "folder-open", variant = "ghost", tooltip = "Open the folder", onClick = "onOpenFolder" }),
      ui.button({ glyph = "close", variant = "ghost", onClick = "onCloseClicked" }),
    }),
    body,
  }))
end

local function load()
  local dir = noctalia.wallpaperDirectory()
  if not dir then
    walls, loading = {}, false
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
    render()
  end)
end

function pick(path)
  current = path
  noctalia.setWallpaper(path)
  render()
end

function onSearch(text)
  query = text or ""
  render()
end

function onShuffle()
  if #walls == 0 then return end
  local choice = walls[math.random(#walls)]
  if #walls > 1 then
    while choice.path == current do choice = walls[math.random(#walls)] end
  end
  pick(choice.path)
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
  render()
  load()
end

function onConfigChanged()
  render()
end
