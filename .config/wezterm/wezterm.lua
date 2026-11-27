local wezterm = require 'wezterm'
local act =  wezterm.action
local mux = wezterm.mux
local nf = wezterm.nerdfonts
local COLORSCHEME = 'Catppuccin Macchiato'
local colors = assert(wezterm.color.get_builtin_schemes()[COLORSCHEME], 'Unknown color scheme: ' .. COLORSCHEME)
local tab_colors = colors.tab_bar or {}
local bar_bg = tab_colors.background or colors.background

local function gradient(from, to, steps)
    return wezterm.color.gradient({ colors = { from, to } }, steps)
end

local bar_shades = gradient(bar_bg, colors.foreground, 21)
local active_tab_colors = tab_colors.active_tab or {}
local active_tab_bg = active_tab_colors.bg_color or bar_shades[4]
local ansi = colors.ansi
local status_base = wezterm.color.parse(bar_bg)
local status_colors = {
    mem = { bg = status_base:lighten_fixed(0.1), fg = gradient(bar_bg, ansi[6], 21)[12] },
    cpu = { bg = status_base:lighten_fixed(0.2), fg = gradient(bar_bg, ansi[5], 21)[16] },
    weather = { bg = status_base:lighten_fixed(0.3), fg = wezterm.color.parse(colors.foreground):desaturate_fixed(1) },
}

local function pi_tab_style(marker, accent)
    return { marker = marker, bg = gradient(bar_bg, accent, 6)[2], fg = accent }
end

wezterm.plugin.require(
  "https://github.com/abidibo/wezterm-sessions"
)

local copy_mode = {}
for _, binding in ipairs(wezterm.gui.default_key_tables().copy_mode) do
    if binding.key ~= 'y' then
        table.insert(copy_mode, binding)
    end
end
table.insert(copy_mode, {
    key = 'y',
    mods = 'NONE',
    action = act.Multiple {
        act.CopyTo 'Clipboard',
        act.CopyMode 'Close',
    },
})


local default_domain = nil
if wezterm.running_under_wsl() then
    default_domain = 'WSL:Ubuntu'
end

local function rename_tab_action()
    return act.PromptInputLine {
        description = 'Rename current tab',
        action = wezterm.action_callback(function(window, pane, line)
            if line and line ~= '' then
                window:active_tab():set_title(line)
            end
        end),
    }
end

local function rename_workspace_action()
    return act.PromptInputLine {
        description = 'Rename current workspace',
        action = wezterm.action_callback(function(window, pane, line)
            if line and line ~= '' then
                mux.rename_workspace(window:active_workspace(), line)
            end
        end),
    }
end

local config = {
    window_decorations = 'RESIZE',
    window_padding = {
        left = 0,
        right = 0,
        top = 0,
        bottom = 0,
    },
    font_size = 13,
    font =  wezterm.font {
        family = 'VictorMono Nerd Font',
    },
    default_domain = default_domain,
    enable_wayland = true,
    freetype_load_target = 'Light',
    freetype_load_flags = 'NO_HINTING|NO_AUTOHINT',
    hyperlink_rules =  wezterm.default_hyperlink_rules(),
    color_scheme = COLORSCHEME,
    -- Expose the CPU segment and inactive tab backgrounds to Pi's footer.
    colors = { indexed = {
        [18] = tostring(status_colors.cpu.bg),
        [19] = (tab_colors.inactive_tab or {}).bg_color or bar_bg,
    } },
    switch_to_last_active_tab_when_closing_tab = true,
    leader = { key = '\\', mods = '', timeout_milliseconds = 1000 },
    disable_default_key_bindings = true,
    mouse_bindings = {
        {
            event = { Up = { streak = 1, button = 'Left' } },
            mods = 'NONE',
            action = act.CompleteSelectionOrOpenLinkAtMouseCursor 'Clipboard',
        },
    },
    key_tables = {
        copy_mode = copy_mode,
    },
    keys = {
        { key = 'h', mods = 'ALT', action = act.ActivatePaneDirection 'Left' },
        { key = 'j', mods = 'ALT', action = act.ActivatePaneDirection 'Down' },
        { key = 'k', mods = 'ALT', action = act.ActivatePaneDirection 'Up' },
        { key = 'l', mods = 'ALT', action = act.ActivatePaneDirection 'Right' },
        { key = '\\', mods = 'LEADER', action = act.SendKey { key = '\\' } },
        { key = '|', mods = 'LEADER|SHIFT', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
        { key = '-', mods = 'LEADER', action = act.SplitVertical { domain = 'CurrentPaneDomain' } },
        { key = 'f', mods = 'LEADER', action = act.ToggleFullScreen },
        { key = 'q', mods = 'LEADER', action = act.ActivateTab(0) },
        { key = 'w', mods = 'LEADER', action = act.ActivateTab(1) },
        { key = 'e', mods = 'LEADER', action = act.ActivateTab(2) },
        { key = 'r', mods = 'LEADER', action = act.ActivateTab(3) },
        { key = 'a', mods = 'LEADER', action = act.ShowLauncherArgs { flags = 'FUZZY|WORKSPACES' } },
        { key = 'z', mods = 'LEADER', action = act.SwitchToWorkspace { name = 'scratch' } },
        { key = 'm', mods = 'LEADER', action = rename_tab_action() },
        { key = 'M', mods = 'LEADER|SHIFT', action = rename_workspace_action() },
        { key = '<', mods = 'LEADER|SHIFT', action = act.MoveTabRelative(-1) },
        { key = '>', mods = 'LEADER|SHIFT', action = act.MoveTabRelative(1) },
        { key = 'p', mods = 'LEADER', action = act.ActivateCommandPalette },
        { key = 'x', mods = 'LEADER', action = act.CloseCurrentPane { confirm = false } },
        { key = 't', mods = 'LEADER', action = act.SpawnTab 'CurrentPaneDomain' },
        { key = 'h', mods = 'LEADER', action = act.SpawnCommandInNewTab { args = { 'htop' } } },
        { key = 'o', mods = 'LEADER', action = act.ActivateLastTab },
        { key = ' ', mods = 'LEADER', action = act.QuickSelect },
        { key = 'c', mods = 'LEADER', action = act.ActivateCopyMode },
        { key = 's', mods = 'LEADER', action = act.Search 'CurrentSelectionOrEmptyString' },
        { key = 'Tab', mods = 'LEADER', action = act.ActivateTabRelative(1) },
        { key = 'Tab', mods = 'LEADER|SHIFT', action = act.ActivateTabRelative(-1) },
        { key = 'Tab', mods = 'CTRL', action = act.ActivateTabRelative(1) },
        { key = 'Tab', mods = 'CTRL|SHIFT', action = act.ActivateTabRelative(-1) },
        { key = 'C', mods = 'CTRL|SHIFT', action = act.CopyTo 'Clipboard' },
        { key = 'V', mods = 'CTRL|SHIFT', action = act.PasteFrom 'Clipboard' },
    },
    use_fancy_tab_bar = false,
    show_new_tab_button_in_tab_bar = false,
    tab_max_width = 32,
    quick_select_patterns = {
        'git push --set-upstream .*'
    },
}

table.insert(config.hyperlink_rules, {
    regex = [[['']([\w\d]{1}[-\w\d]+)(/){1}([-\w\d\.]+)['']?]],
    format = 'https://www.github.com/$1/$3',
})

wezterm.on('window-resized', function(window)
    local overrides = window:get_config_overrides() or {}
    local enable_tab_bar = not window:get_dimensions().is_full_screen
    if overrides.enable_tab_bar ~= enable_tab_bar then
        overrides.enable_tab_bar = enable_tab_bar
        window:set_config_overrides(overrides)
    end
end)

local INTERVAL = 5*60
local counter = 0
local weather = ''
local cpu_buf = {}
local mem_buf = {}
local LENGTH = 7

local function buf_init(buf, n)
    for i = 1, n do
        buf[i] = '▁'
    end
end

local function bar(num)
    local dots = math.ceil(num / 12.5)
    if dots == 0 then dots = 1 end
    local unicode = {'▁', '▂', '▃', '▄', '▅', '▆', '▇', '█'}
    return unicode[dots]
end

local function buf_shift(buf, num)
    table.remove(buf, 1)
    buf[LENGTH] = bar(num)
end

buf_init(cpu_buf, LENGTH)
buf_init(mem_buf, LENGTH)

wezterm.on('update-right-status', function(window)
    if counter <= 0 then
        local success, stdout, _ = wezterm.run_child_process{'curl', 'wttr.in/Moscow?format=1'}
        if success and stdout:len() < 100 then
            weather = stdout
        else
            weather = ''
        end
        counter = INTERVAL
    else
        counter = counter - 1
    end

    local _, cpu, _ = wezterm.run_child_process{'bash', os.getenv('HOME')..'/.config/wezterm/cpu.sh'}
    local _, mem, _ = wezterm.run_child_process{'bash', os.getenv('HOME')..'/.config/wezterm/mem.sh'}

    buf_shift(cpu_buf, tonumber(cpu))
    buf_shift(mem_buf, tonumber(mem))

    local separator = nf.ple_lower_right_triangle
    -- local separator_left = nf.ple_lower_left_triangle
    -- local separator_inner = nf.ple_forwardslash_separator
    -- local separator_inner_left = nf.ple_backslash_separator

    local cells = {}
    local function segment(style, value)
        table.insert(cells, { Foreground = { Color = style.bg } })
        table.insert(cells, { Text = separator })
        table.insert(cells, { Background = { Color = style.bg } })
        table.insert(cells, { Foreground = { Color = style.fg } })
        table.insert(cells, { Text = value })
    end

    segment(status_colors.mem, table.concat(mem_buf, '') .. ' ')
    segment(status_colors.cpu, table.concat(cpu_buf, '') .. ' ')
    segment(status_colors.weather, weather)
    window:set_right_status(wezterm.format(cells))
end)

local pi_tab_styles = {
    ['+'] = pi_tab_style('✓ ', ansi[3]), -- green
    ['?'] = pi_tab_style('! ', ansi[2]), -- red
    ['>'] = { marker = '○ ' },
}

local seen_pi_completion = {}
local pi_tab_prefix = 'π - '

local function decode_pi_tab(value)
    value = value or ''
    local state = value:sub(1, 1)
    if state == '+' then
        local completion, title = value:match('^%+([%x%-]+):(.*)$')
        if completion then
            return state, title, completion
        end
    end
    return state, value:sub(2)
end

wezterm.on('update-status', function(window, pane)
    if not pane or not window:is_focused() then return end

    local _, _, completion = decode_pi_tab(pane:get_user_vars().PI_TAB)
    local pane_id = pane:pane_id()
    if completion and seen_pi_completion[pane_id] ~= completion then
        seen_pi_completion[pane_id] = completion
        -- Repaint without switching tabs or changing the title.
        window:perform_action(act.ActivateTabRelative(0), pane)
    end
end)

local function tab_title(tab)
    local pane = tab.active_pane
    local state, pi_title, completion = decode_pi_tab((pane.user_vars or {}).PI_TAB)
    local title = tab.tab_title
    if not title or title == '' then
        local cwd = pane.current_working_dir
        local path = cwd and cwd.file_path
        local directory = path and (path:match('([^/\\]+)[/\\]*$') or path)
        title = pi_title ~= '' and pi_title or directory or pane.title
    end
    -- Add the prefix only at display time, outside Pi's generated-title limit.
    if state ~= '' and title:sub(1, #pi_tab_prefix) ~= pi_tab_prefix then
        title = pi_tab_prefix .. title
    end
    local style = pi_tab_styles[state]
    if completion and seen_pi_completion[pane.pane_id] == completion then
        style = nil
    end
    return title, style
end

local function tab_background(tab, pi_style)
    return pi_style and pi_style.bg or (tab.is_active and active_tab_bg or status_colors.cpu.bg)
end

local function tab_separator(tab, next_tab, bg, next_bg)
    if next_tab and not tab.is_active and not next_tab.is_active and tostring(bg) == tostring(next_bg) then
        -- Keep the shared fill continuous, with a diagonal in the bar's background color.
        return bg, bar_bg, nf.ple_backslash_separator
    end
    return next_bg or bar_bg, bg, nf.ple_lower_left_triangle
end

wezterm.on('format-tab-title', function(tab, tabs)
    local title, pi_style = tab_title(tab)
    local bg = tab_background(tab, pi_style)
    local next_tab = tabs[tab.tab_index + 2] -- tab_index is zero-based
    local next_bg
    if next_tab then
        local _, next_style = tab_title(next_tab)
        next_bg = tab_background(next_tab, next_style)
    end
    local edge_bg, edge_fg, separator = tab_separator(tab, next_tab, bg, next_bg)

    local cells = { { Background = { Color = bg } } }
    if pi_style and pi_style.fg then
        table.insert(cells, { Foreground = { Color = pi_style.fg } })
    end
    table.insert(cells, { Text = ' ' .. (pi_style and pi_style.marker or '') .. title .. ' ' })
    table.insert(cells, { Background = { Color = edge_bg } })
    table.insert(cells, { Foreground = { Color = edge_fg } })
    table.insert(cells, { Text = separator })
    return cells
end)

return config
