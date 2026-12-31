--!strict
-- Option+I: the left side of the top bar switches between your spaces and the app you're in.
-- The widgets in shell/widgets/workspaces and shell/widgets/current-app read the "spaces" value set here.

local MENUS = "/Users/bryceroberts/.config/omniwm/menus/menus"

-- Asks the front app for its menu names. They only show while the spaces are hidden.
local function readMenus()
    if omniwm.store.get("spaces") == "hidden" then
        omniwm.launch({ MENUS, "list" }, function(result: ConfigLaunchResult)
            if result.code == 0 and result.stdout ~= "" and #result.stdout < 4000 then
                omniwm.dispatch("shell", "set", "menus", result.stdout)
            end
        end)
    end
end

local function show(state: string)
    omniwm.dispatch("shell", "set", "spaces", state)
    readMenus()
end

omniwm.on("app.activated", function()
    readMenus()
    omniwm.timer({ afterSeconds = 2 }, readMenus) -- an app that just opened may not have its menus yet
end)

-- What a click on a menu's name in the bar runs. 1 is the app's own menu, 2 is usually File.
for index = 1, 14 do
    omniwm.command("Open menu " .. index, function()
        omniwm.launch({ MENUS, "open", tostring(index) })
    end, { fromWidgets = true })
end

omniwm.keymap.set("Option+I", function()
    local state = if omniwm.store.get("spaces") == "hidden" then "shown" else "hidden"
    omniwm.store.set("spaces", state)
    show(state)
end, { label = "Show or hide spaces" })

-- Option+Shift+I: the real macOS menu bar.
omniwm.keymap.set("Option+Shift+I", omniwm.cmd.toggleWorkspaceBar(), { label = "Show the macOS menu bar" })

-- The focus timer. Saved as "running <when it ends>" or "paused <seconds left>"; shell/widgets/focus-timer shows it.
local alarm: ConfigTimer? = nil

local function focus(): (string?, number)
    local state, seconds = string.match(tostring(omniwm.store.get("focus") or ""), "^(%a+) (%d+)$")
    return state, tonumber(seconds) or 0
end

local function setFocus(value: string)
    omniwm.store.set("focus", value)
    omniwm.dispatch("shell", "set", "focus", value)
end

-- Ends the timer if its time is up, or comes back when it will be.
local function watchFocus()
    if alarm then
        alarm.cancel()
        alarm = nil
    end
    local state, ends = focus()
    if state ~= "running" then
        return
    end
    local left = ends - os.time()
    if left > 0 then
        alarm = omniwm.timer({ afterSeconds = left }, watchFocus)
        return
    end
    setFocus("off")
    omniwm.notify("Focus time is up")
    omniwm.launch({ "/usr/bin/afplay", "/System/Library/Sounds/Glass.aiff" })
end

local function startFocus(minutes: number)
    setFocus("running " .. os.time() + minutes * 60)
    watchFocus()
end

local function pauseFocus()
    local state, seconds = focus()
    if state == "running" then
        setFocus("paused " .. math.max(1, seconds - os.time()))
    elseif state == "paused" then
        setFocus("running " .. os.time() + seconds)
    end
    watchFocus()
end

for _, minutes in { 25, 50, 90 } do
    omniwm.command("Focus: " .. minutes .. " minutes", function()
        startFocus(minutes)
    end, { fromWidgets = true })
end
omniwm.command("Focus: pause or resume", pauseFocus, { fromWidgets = true })
omniwm.command("Focus: add 5 minutes", function()
    local state, seconds = focus()
    if state then
        setFocus(state .. " " .. seconds + 5 * 60)
        watchFocus()
    end
end, { fromWidgets = true })
omniwm.command("Focus: stop", function()
    setFocus("off")
    watchFocus()
end, { fromWidgets = true })

-- Option+T: start 25 minutes, or pause and resume.
omniwm.keymap.set("Option+T", function()
    if focus() then
        pauseFocus()
    else
        startFocus(25)
    end
end, { label = "Focus timer" })

omniwm.on("system.wake", watchFocus) -- it may have ended while the Mac slept

-- OmniWM forgets these values when it quits, so put the last ones back.
omniwm.timer({ afterSeconds = 1 }, function()
    omniwm.dispatch("shell", "set", "focus", tostring(omniwm.store.get("focus") or "off"))
    watchFocus()
    show(if omniwm.store.get("spaces") == "hidden" then "hidden" else "shown")
end)
