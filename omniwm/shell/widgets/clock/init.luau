-- Date and time with seconds, like the Mac's. Click for your Google calendar and the focus timer.
-- Google's events arrive through the Mac's own Calendar sync; clicking one opens that day in Google Calendar.
local look = require("../lib/look")
local calendar = require("../lib/calendar")
local focus = require("../lib/focus")
local hidden = require("../lib/hidden-calendars")

interval = 1

local GOOGLE = "https://calendar.google.com/calendar/r"
local EVENTS = 6

function render(ctx: Context)
    return look.bar(ctx, { onClick = ui.popout, gap = 8,
        look.text{ text = (string.gsub(os.date("%a %b %d"), " 0", " ")), size = 13, color = "secondaryForeground" },
        look.text{ text = os.date("%H:%M:%S"), size = 13, weight = "medium", reserve = "00:00:00" },
        ui.box{ w = 6, h = 1 } }) -- room for the dot macOS puts in the corner while the screen or mic is in use
end

local function opener(url: string)
    return function()
        omniwm.open(url)
        omniwm.run("shell toggle clock") -- close this panel
    end
end

function popout(ctx: Context)
    local m = calendar.model(ctx)
    if m and m.agenda then
        local now = ctx.data.seconds
        m.open = opener(GOOGLE)
        m.agenda = {}
        for _, event in ctx.data.calendar.events do
            if event["end"] > now and not hidden[event.calendar] and #m.agenda < EVENTS then
                local minutes = math.ceil((event.start - now) / 60)
                m.agenda[#m.agenda + 1] = { title = event.title, color = event.color, day = event.day,
                    when = if event.allDay then "All day" else event.time,
                    countdown = if event.allDay or minutes >= 60 then nil
                        elseif minutes <= 0 then "Now" else string.format("In %d min", minutes),
                    open = opener(GOOGLE .. "/day/" .. os.date("%Y/%m/%d", event.start)) }
            end
        end
    end
    return look.panel(ctx, { calendar.content(ctx, nil, m),
        ui.row{ w = look.width, gap = 6,
            look.text{ text = "Focus", size = 13, color = "secondaryForeground" },
            focus.button("25 min", "Focus: 25 minutes", "clock"),
            focus.button("50 min", "Focus: 50 minutes", "clock"),
            focus.button("90 min", "Focus: 90 minutes", "clock") } })
end
