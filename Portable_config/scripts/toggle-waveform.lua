-- toggle-waveform.lua

local utils = require("mp.utils")

-- This is the exact command that the controller listens for
-- (see uosc-waveform.lua: register_script_message("uosc-waveform-toggle", ...))
local RUNTIME_TOGGLE_COMMAND = "script-message uosc-waveform-toggle"

-- Must match "button:waveform" in uosc.conf
local BUTTON_NAME = "waveform"

local enabled = false

local function get_config_path()
    return mp.command_native({"expand-path", "~~/script-opts/uosc-waveform.conf"})
end

-- Returns: lines, index of the enabled= line, indent, value
-- or nil plus an error message
local function read_config()
    local file = io.open(get_config_path(), "r")
    if not file then
        return nil, "Cannot open uosc-waveform.conf"
    end

    local lines = {}
    for line in file:lines() do
        table.insert(lines, line)
    end
    file:close()

    for i, line in ipairs(lines) do
        local indent, value = line:match("^(%s*)enabled%s*=%s*(%S+)")
        if indent then
            return lines, i, indent, value:lower()
        end
    end
    return nil, "No enabled= line found"
end

-- Push the current look of the button to uosc
local function update_button()
    mp.commandv("script-message-to", "uosc", "set-button", BUTTON_NAME, utils.format_json({
        icon = "waves",
        active = enabled,
        tooltip = enabled and "Waveform: on" or "Waveform: off",
        command = "script-binding " .. mp.get_script_name() .. "/toggle-waveform",
    }))
end

local function toggle()
    local lines, idx, indent, value = read_config()
    if not lines then
        mp.osd_message(idx, 3) -- second return value is the error message
        return
    end

    if value ~= "yes" and value ~= "no" then
        mp.osd_message("Unexpected value: " .. value, 3)
        return
    end
    local new_value = value == "yes" and "no" or "yes"

    -- 1) Persist the new state to the config file.
    lines[idx] = indent .. "enabled=" .. new_value
    local out = io.open(get_config_path(), "w")
    if not out then
        mp.osd_message("Cannot write uosc-waveform.conf", 3)
        return
    end
    for _, line in ipairs(lines) do
        out:write(line, "\n")
    end
    out:close()

    -- 2) Flip the running script's state (this is what Alt+W does).
    mp.command(RUNTIME_TOGGLE_COMMAND)

    -- 3) Update the button.
    enabled = new_value == "yes"
    update_button()

    mp.osd_message("Waveform " .. (enabled and "enabled" or "disabled"), 2)
end

mp.add_key_binding(nil, "toggle-waveform", toggle)

-- Initial state comes from the config file
local lines, _, _, value = read_config()
enabled = lines ~= nil and value == "yes"

-- uosc announces itself when it loads; resend in case it loaded after this script
mp.register_script_message("uosc-version", update_button)
update_button()