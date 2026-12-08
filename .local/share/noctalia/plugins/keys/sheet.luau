--!nonstrict
-- Shortcut sheet: re-reads niri's bind file on every open, so it never drifts
-- from the real binds. Only binds with a hotkey-overlay-title are listed; the
-- "═══" banner comments in the file become the section cards.

local COLUMNS = 3
local MONO = "JetBrainsMono Nerd Font"

local SECTION_GLYPHS = {
  ["Session and Niri"] = "settings",
  ["Noctalia shell"] = "layout-dashboard",
  ["Apps"] = "apps",
  ["Windows"] = "app-window",
  ["Columns and sizes"] = "columns",
  ["Focus"] = "focus-2",
  ["Move"] = "arrows-move",
  ["Monitors"] = "device-desktop",
  ["Workspaces"] = "layout-grid",
  ["Screenshots"] = "camera",
  ["Media and hardware keys"] = "music",
  ["Window switcher"] = "switch-horizontal",
}

-- XKB names that read badly on a keycap.
local KEY_NAMES = {
  Return = "Enter", Escape = "Esc", Slash = "/", Comma = ",", Period = ".",
  Minus = "-", Equal = "=", BracketLeft = "[", BracketRight = "]",
  Semicolon = ";", Apostrophe = "'", Grave = "`", Backslash = "\\",
  Print = "PrtSc", Space = "Space", Tab = "Tab", Page_Up = "PgUp", Page_Down = "PgDn",
  Left = "←", Right = "→", Up = "↑", Down = "↓",
  WheelScrollUp = "Wheel ↑", WheelScrollDown = "Wheel ↓",
  WheelScrollLeft = "Wheel ←", WheelScrollRight = "Wheel →",
  XF86AudioRaiseVolume = "Vol +", XF86AudioLowerVolume = "Vol −",
  XF86AudioMute = "Mute", XF86AudioMicMute = "Mic mute",
  XF86AudioPlay = "Play", XF86AudioPause = "Pause", XF86AudioNext = "Next",
  XF86AudioPrev = "Prev", XF86AudioStop = "Stop",
  XF86MonBrightnessUp = "Bright +", XF86MonBrightnessDown = "Bright −",
}

local sections = {} -- { { name, binds = { { keys = {...}, title, also } } } }
local total = 0
local query = ""

local function prettyKey(k)
  return KEY_NAMES[k] or k:gsub("^XF86", "")
end

-- Input: binds.awk output, one "S\tsection" or "B\tchord\ttitle" per line.
local function parse(text)
  sections, total = {}, 0
  local current = nil
  for line in text:gmatch("[^\n]+") do
    local kind, a, b = line:match("^(%u)\t([^\t]*)\t?(.*)$")
    if kind == "S" then
      current = { name = a, binds = {} }
      table.insert(sections, current)
    elseif kind == "B" then
      if not current then
        current = { name = "Other", binds = {} }
        table.insert(sections, current)
      end
      local also = b:match("<i>%((.-)%)</i>")
      if also then
        also = also:gsub("[%w_]+", function(w) return KEY_NAMES[w] end)
      end
      local title = b:gsub("<[^>]+>", ""):gsub("%(also[^)]*%)", "")
      title = title:match("^(.-)%s*$")
      local keys = {}
      for part in a:gmatch("[^%+]+") do
        table.insert(keys, prettyKey(part))
      end
      table.insert(current.binds, { keys = keys, title = title, also = also, chord = a })
      total += 1
    end
  end
  -- Drop banners that hold no titled binds.
  local kept = {}
  for _, s in ipairs(sections) do
    if #s.binds > 0 then table.insert(kept, s) end
  end
  sections = kept
end

local function matches(b, q)
  if q == "" then return true end
  local hay = (b.title .. " " .. b.chord .. " " .. (b.also or "")):lower()
  return hay:find(q, 1, true) ~= nil
end

local function keycap(text)
  return ui.row({
    fill = "surface_container_highest",
    border = "outline_variant/0.6",
    borderWidth = 1,
    radius = 7,
    paddingH = 7,
    paddingV = 3,
  }, {
    ui.label({ text = text, fontSize = 11, fontWeight = "bold", fontFamily = MONO, color = "on_surface" }),
  })
end

local function bindRow(b)
  local caps = {}
  for i, k in ipairs(b.keys) do
    if i > 1 then
      table.insert(caps, ui.label({ text = "+", fontSize = 10, color = "on_surface_variant" }))
    end
    table.insert(caps, keycap(k))
  end
  local text = {
    ui.label({ text = b.title, fontSize = 12, color = "on_surface", maxLines = 2 }),
  }
  if b.also then
    table.insert(text, ui.label({ text = b.also, fontSize = 10, color = "on_surface_variant", fontFamily = MONO }))
  end
  return ui.row({ align = "center", gap = 12 }, {
    ui.column({ flexGrow = 1, gap = 2 }, text),
    ui.row({ align = "center", gap = 4 }, caps),
  })
end

local function sectionCard(s, binds)
  local rows = {
    ui.row({ align = "center", gap = 8 }, {
      ui.row({ fill = "primary/0.16", radius = 8, padding = 5 }, {
        ui.glyph({ name = SECTION_GLYPHS[s.name] or "keyboard", size = 14, color = "primary" }),
      }),
      ui.label({ text = s.name, fontSize = 13, fontWeight = "bold", color = "primary", flexGrow = 1 }),
      ui.label({ text = tostring(#binds), fontSize = 11, fontFamily = MONO, color = "on_surface_variant" }),
    }),
    ui.separator({ color = "outline_variant/0.35", spacing = 2 }),
  }
  for _, b in ipairs(binds) do
    table.insert(rows, bindRow(b))
  end
  return ui.column({
    fill = "surface_container/0.55",
    border = "outline_variant/0.35",
    borderWidth = 1,
    radius = 16,
    padding = 14,
    gap = 10,
  }, rows)
end

local function render()
  local q = query:lower()
  -- Greedy masonry: each card goes to the currently shortest column.
  local cols, heights = {}, {}
  for i = 1, COLUMNS do cols[i], heights[i] = {}, 0 end
  local shown = 0
  for _, s in ipairs(sections) do
    local binds = {}
    for _, b in ipairs(s.binds) do
      if matches(b, q) then table.insert(binds, b) end
    end
    if #binds > 0 then
      local best = 1
      for i = 2, COLUMNS do
        if heights[i] < heights[best] then best = i end
      end
      table.insert(cols[best], sectionCard(s, binds))
      heights[best] += #binds + 2
      shown += #binds
    end
  end

  local body
  if shown == 0 then
    body = ui.column({ flexGrow = 1, align = "center", justify = "center", gap = 8 }, {
      ui.glyph({ name = "search-off", size = 32, color = "on_surface_variant" }),
      ui.label({ text = "No shortcut matches “" .. query .. "”", fontSize = 13, color = "on_surface_variant" }),
    })
  else
    local columnNodes = {}
    for i = 1, COLUMNS do
      table.insert(columnNodes, ui.column({ flexGrow = 1, gap = 14, align = "stretch" }, cols[i]))
    end
    body = ui.scroll({ flexGrow = 1 }, {
      ui.row({ gap = 14, align = "start" }, columnNodes),
    })
  end

  panel.render(ui.column({ flexGrow = 1, padding = 22, gap = 18, align = "stretch" }, {
    ui.row({ align = "center", gap = 14 }, {
      ui.row({ fill = "primary/0.18", radius = 14, padding = 10 }, {
        ui.glyph({ name = "keyboard", size = 22, color = "primary" }),
      }),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = "Keyboard shortcuts", fontSize = 20, fontWeight = "bold", color = "on_surface" }),
        ui.label({
          text = "Mod is the Super key  ·  type to filter  ·  Esc closes",
          fontSize = 11, color = "on_surface_variant",
        }),
      }),
      ui.input({ placeholder = "Search shortcuts", width = 300, focus = true, onChange = "onSearch" }),
      ui.button({ glyph = "close", variant = "ghost", onClick = "onCloseClicked" }),
    }),
    body,
    ui.row({ justify = "space_between", align = "center" }, {
      ui.label({
        text = (q == "" and tostring(total) or (tostring(shown) .. " of " .. tostring(total))) .. " shortcuts",
        fontSize = 11, fontFamily = MONO, color = "on_surface_variant",
      }),
      ui.label({ text = noctalia.getConfig("binds_file"), fontSize = 11, fontFamily = MONO, color = "on_surface_variant/0.7" }),
    }),
  }))
end

-- Parsing runs in awk: string work inside a callback trips the per-call CPU budget.
local function load()
  local file = noctalia.expandPath(noctalia.getConfig("binds_file"))
  noctalia.runAsync({ "awk", "-f", noctalia.pluginDir() .. "/binds.awk", file }, function(result)
    if result.exitCode == 0 then
      parse(result.stdout)
    else
      sections, total = {}, 0
      noctalia.log("evee/keys: cannot read " .. file .. ": " .. result.stderr)
    end
    render()
  end)
end

function onSearch(text)
  query = text or ""
  render()
end

function onCloseClicked()
  panel.close()
end

function onOpen(_context)
  query = ""
  render()
  load()
end

function onConfigChanged()
  load()
end
