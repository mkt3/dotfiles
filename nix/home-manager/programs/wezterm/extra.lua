local wezterm = require 'wezterm'
local act = wezterm.action

local function file_exists(path)
  local file = io.open(path, 'r')
  if file then
    file:close()
    return true
  end
  return false
end

local function single_line(text)
  return (text:gsub('[\r\n]+', ' '))
end

local function notify(title, message)
  if notify_send then
    wezterm.background_child_process { notify_send, title, message }
  else
    local script = [[
      on run argv
        display notification (item 2 of argv) with title (item 1 of argv)
      end run
    ]]
    wezterm.background_child_process { 'osascript', '-e', script, '--', single_line(title), single_line(message) }
  end
end

local function command_for_tty(clients, tty)
  for line in clients:gmatch('[^\r\n]+') do
    local client_tty, command = line:match('^([^\t]+)\t(.+)$')
    if client_tty == tty then
      return command
    end
  end

  return nil
end

local function tmux_current_command(pane)
  if not tmux then
    return nil
  end

  local tty = pane:get_tty_name()
  if tty == nil or tty == '' then
    return nil
  end

  local success, clients = wezterm.run_child_process {
    tmux,
    'list-clients',
    '-F',
    '#{client_tty}\t#{pane_current_command}',
  }
  if not success then
    return nil
  end

  return command_for_tty(clients, tty)
end

local function is_yazi_pane(pane)
  local process_name = pane:get_foreground_process_name() or ''
  local basename = process_name:match('[^/]+$')
  if basename == nil or basename == 'tmux' or basename == 'tmux: client' then
    return tmux_current_command(pane) == 'yazi'
  end
  return basename == 'yazi'
end

local function paste_or_yazi_paste(window, pane)
  local action = is_yazi_pane(pane) and act.SendKey { key = 'p', mods = 'CTRL' }
    or act.PasteFrom 'Clipboard'
  window:perform_action(action, pane)
end

local function parse_agent_notification(value)
  local title, message = value:match('^([^\n]*)\n?(.*)$')
  if title == nil or title == '' then
    title = 'Codex'
  end
  if message == nil or message == '' then
    message = 'Hook completed'
  end

  return title, message
end

wezterm.on('user-var-changed', function(window, pane, name, value)
  if name == 'agent_notify' then
    notify(parse_agent_notification(value))
  elseif name == 'tmux_state' or name == 'ssh_host' then
    -- cli list exposes tab_title but not user variables.
    local vars = pane:get_user_vars()
    local host = vars.ssh_host or 'local'
    local state = vars.tmux_state or ''
    local tab = pane:tab()
    if tab then
      tab:set_title(state == '' and (vars.ssh_host or '') or
        ('ghq:' .. host .. ':' .. pane:pane_id() .. ':' .. state))
    end
  end
end)

wezterm.on('format-tab-title', function(tab)
  local vars = tab.active_pane.user_vars
  local state = vars.tmux_state or ''
  local label = state:match('^%d+:repo:.*/([^/]+)$') or state:match('^%d+:other:(.+)$')
  if state:match('^%d+:main$') then label = 'main' end
  if label then return (vars.ssh_host or 'local') .. ':' .. label end
  if vars.ssh_host then return vars.ssh_host end
end)

local keys = {
  -- Preserve a distinct multiline key for programs such as Codex CLI.
  -- Plain Enter retains WezTerm's default CR (\r); Shift+Enter sends LF (Ctrl+J).
  { key = 'Enter', mods = 'SHIFT', action = act.SendString '\x0a' },

  { key = 'q', mods = 'CTRL', action = act.SendString '\x11' },
  { key = '/', mods = 'CTRL', action = act.SendKey { key = '_', mods = 'CTRL' } },

  { key = 't', mods = 'CMD', action = act.SpawnTab 'CurrentPaneDomain' },
  { key = 'w', mods = 'CMD', action = act.CloseCurrentTab { confirm = false } },
  { key = 'v', mods = 'CMD', action = wezterm.action_callback(paste_or_yazi_paste) },
  {
    key = 's',
    mods = 'CMD',
    action = act.SpawnCommandInNewTab {
      -- The login profile sets up the SSH agent and PATH for GUI-launched tabs.
      args = { os.getenv('SHELL') or '/bin/zsh', '-lc', ssh_picker },
    },
  },
}

return {
  front_end = file_exists('/proc/driver/nvidia/version') and 'OpenGL' or 'WebGpu',
  keys = keys,
}
