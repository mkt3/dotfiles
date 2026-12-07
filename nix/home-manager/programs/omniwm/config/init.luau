--!strict
local wm = omniwm
local toggleFinder = wm.cmd.scratchpad("toggle", 1)

local function finderWindow(ctx: ConfigContext): ConfigWindowRow?
    for _, window in ctx.windows or {} do
        if window.bundleId == "com.apple.finder" and window.scratchpadSlot == 1 then
            return window
        end
    end
    return nil
end

local waiting = false
local reads: ConfigReadOptions = { reads = { "windows", "details" } }

local function launchAndWaitForFinder()
    waiting = true
    wm.launch({ "/usr/bin/open", "-a", "Finder" })
    local attempts = 0
    local timer: ConfigTimer
    timer = wm.timer({ everySeconds = 1 }, function(current: ConfigContext)
        attempts += 1
        local window = finderWindow(current)
        if not window and attempts < 5 then return end
        timer.cancel()
        waiting = false
        if window and window.hiddenReason == "scratchpad" then
            wm.dispatch(toggleFinder)
        end
    end, reads)
end

wm.keymap.set("Shift+Command+F", function(ctx: ConfigContext)
    if waiting then return end
    if finderWindow(ctx) then
        wm.dispatch(toggleFinder)
        return
    end
    launchAndWaitForFinder()
end, reads)
