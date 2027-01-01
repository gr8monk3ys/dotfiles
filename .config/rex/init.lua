-- Rex (https://www.superlogical.com/rex): Ghostty's keys and look, plus one
-- key per agent. See README.md. After an edit: `rex config check`, then
-- `rex config reload`.

local home = os.getenv("HOME")

-- Keys: the same as .config/ghostty/config ---------------------------------

for key, direction in pairs{ h = "left", j = "down", k = "up", l = "right" } do
  rex.bind("cmd+" .. key, "pane.focus." .. direction)
  rex.bind("ctrl+cmd+" .. key, "pane.resize", { direction = direction })
end
rex.bind("cmd+enter", "pane.zoom")
rex.bind("shift+cmd+e", "pane.balance")
rex.bind("shift+cmd+left", "client.tab.previous")
rex.bind("shift+cmd+right", "client.tab.next")
rex.bind("cmd+up", "client.scroll.page_up")
rex.bind("cmd+down", "client.scroll.page_down")
rex.bind("cmd+f", "client.window.fullscreen.toggle")

-- Rex's own actions whose default key is taken above.
rex.bind("cmd+s", "session.switch")
rex.bind("shift+cmd+f", "client.find.open")
rex.bind("shift+cmd+up", "client.prompt.previous")
rex.bind("shift+cmd+down", "client.prompt.next")

-- Projects and agents ------------------------------------------------------

-- A shell that types `input` itself, so the program gets .zshrc's PATH and
-- leaves a prompt behind when it ends.
local function shell(cwd, input)
  return rex.layout.block{
    flavor = "com.superlogical.terminal.shell",
    options = { cwd = cwd, initial_input = input and input .. "\r" },
  }
end

local function try(result, err)
  if err ~= nil then error(err, 0) end
  return result
end

-- Every git repository in ~, ~/code and ~/code/<group>, last used first.
local function projects()
  local found = try(rex.exec{ "sh", "-c",
    "ls -1t ~/code/*/.git/logs/HEAD ~/code/*/*/.git/logs/HEAD ~/*/.git/logs/HEAD 2>/dev/null" })
  local items = { { id = home .. "/code", title = "code", subtitle = "all repositories", icon = "folder" } }
  for dir in found.stdout:gmatch("([^\n]+)/%.git/logs/HEAD") do
    items[#items + 1] = { id = dir, title = dir:match("[^/]+$"), subtitle = dir:gsub("^" .. home, "~"), icon = "branch" }
  end
  return items
end

rex.action{
  name = "project",
  title = "Open Project…",
  description = "One session per repository: Claude Code on the left, a shell on the right.",
  keywords = "repo repository claude code",
  run = function()
    local dir = rex.ui.pick{ title = "Open project", placeholder = "Filter projects", items = projects() }
    if dir == nil then return end
    local label = dir:match("[^/]+$")
    for _, session in ipairs(try(rex.call("session.list")).sessions) do
      if session.label == label then
        rex.client.queue("session.select", { session_id = session.session_id })
        return
      end
    end
    local made = try(rex.call("session.create", {
      label = label,
      initial_windows = { { layout = rex.layout.horizontal(0.6, shell(dir, "claude"), shell(dir)) } },
    }))
    rex.client.queue("session.select", { session_id = made.session_id })
  end,
}
rex.bind("cmd+o", "project")

for _, tool in ipairs{
  { name = "claude", title = "Claude Code", key = "shift+cmd+a" },
  { name = "codex", title = "Codex", key = "shift+cmd+x" },
  { name = "lazygit", title = "lazygit", key = "shift+cmd+l" },
} do
  rex.action{
    name = tool.name,
    title = tool.title .. " Beside This",
    description = "Opens it in a split, in this pane's directory.",
    run = function()
      -- Not "pwd": zsh does not report its directory to the terminal.
      local process = try(rex.block.call("com.superlogical.terminal", "process", {}))
      try(rex.session.new_split{
        direction = "horizontal",
        side = "after",
        focus = true,
        layout = shell(process.foreground and process.foreground.cwd, tool.name),
      })
    end,
  }
  rex.bind(tool.key, tool.name)
end

-- Look ---------------------------------------------------------------------

-- The app keeps its own settings, so they are applied by an action: run
-- "Apply Field Notebook Look" once per Mac, and again after a palette change.
local look = {
  ["interface.appearance.scheme"] = "dark",
  ["interface.appearance.style"] = "glass",
  ["interface.appearance.tint"] = true,
  ["interface.active_panes.active_border"] = true,
  ["interface.active_panes.active_border_color"] = "green",
  ["interface.inactive_panes.content_opacity"] = 85,
  ["interface.pane_padding.horizontal"] = 10,
  ["interface.pane_padding.vertical"] = 10,
  ["interface.tabs.shell_icon_theme"] = "theme",
  ["interface.undo_close.confirm"] = "automatic",
  ["terminal.typography.font"] = "BlexMono Nerd Font",
  ["terminal.typography.size"] = 15,
  ["terminal.typography.line_height"] = 20,
  ["terminal.advanced_fonts.fallback_fonts"] = "JetBrainsMono Nerd Font",
  ["terminal.advanced_fonts.ligatures"] = true,
  ["terminal.colors.display_p3"] = true,
  ["terminal.cursor.style"] = "block",
  ["terminal.keyboard.option"] = "sends_alt",
  ["terminal.selection.copy_on_select"] = true,
  -- An agent that waits for an answer should be seen from another app.
  ["notifications.activity.system_notifications"] = true,
  ["notifications.activity.dock_badge"] = true,
}

rex.action{
  name = "look",
  title = "Apply Field Notebook Look",
  description = "Ghostty's theme, font and spacing, from the dotfiles.",
  keywords = "theme rice palette font",
  run = function()
    rex.client.queue("client.theme.import", { path = home .. "/.config/ghostty/themes/field-notebook" })
    for name, value in pairs(look) do
      rex.client.queue("client.setting." .. name, { value = value })
    end
  end,
}
