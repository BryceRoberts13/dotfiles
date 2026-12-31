-- The focus timer, only here while one is going. Start one from the clock's panel or with Option+T.
local look = require("../lib/look")
local focus = require("../lib/focus")

interval = 1

function render(ctx: Context)
    local state, seconds = string.match(ctx.data.vars.focus or "", "^(%a+) (%d+)$")
    if not state then
        return ui.box{ w = 0, h = 0 }
    end
    local paused = state == "paused"
    local left = math.max(0, if paused then tonumber(seconds) else tonumber(seconds) - os.time())
    return look.bar(ctx, { onClick = ui.popout, gap = 5,
        look.glyph{ name = if paused then "pause.fill" else "timer", size = 13, color = "accent" },
        look.text{ text = string.format("%d:%02d", left // 60, left % 60), size = 13, weight = "medium", reserve = "00:00",
            color = if paused then "secondaryForeground" else "foreground" } })
end

function popout(ctx: Context)
    local paused = string.find(ctx.data.vars.focus or "", "^paused") ~= nil
    return look.panel(ctx, { ui.row{ w = 230, gap = 6,
        focus.button(if paused then "Resume" else "Pause", "Focus: pause or resume"),
        focus.button("+5 min", "Focus: add 5 minutes"),
        focus.button("Stop", "Focus: stop", "focus-timer") } })
end
