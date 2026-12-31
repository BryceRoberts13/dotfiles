-- What's next on your calendar, from an hour before it starts until five minutes in. Click for the calendar.
local look = require("../lib/look")
local hidden = require("../lib/hidden-calendars")

interval = 10

local BEFORE = 60 * 60
local AFTER = 5 * 60

function render(ctx: Context)
    local calendar = ctx.data.calendar
    local now = ctx.data.seconds
    local soonest: CalendarEvent? = nil
    for _, event in if calendar and calendar.access == "full" then calendar.events else {} do
        if not event.allDay and not hidden[event.calendar] and event.start - now <= BEFORE
            and now - event.start < AFTER and event["end"] > now
            and (not soonest or event.start < soonest.start) then
            soonest = event
        end
    end
    if not soonest then
        return ui.box{ w = 0, h = 0 }
    end
    local minutes = math.ceil((soonest.start - now) / 60)
    return look.bar(ctx, { onClick = "shell toggle clock", gap = 6, help = soonest.title .. ", " .. soonest.time,
        ui.box{ w = 3, h = 14, radius = 1.5, fill = soonest.color },
        look.text{ text = soonest.title, size = 13, maxWidth = 110 },
        look.text{ text = if minutes <= 0 then "now" else string.format("in %dm", minutes), size = 13,
            color = if minutes <= 5 then "accent" else "secondaryForeground" } })
end
