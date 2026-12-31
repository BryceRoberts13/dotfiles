-- The focus timer's buttons. ../../init.luau keeps the time and declares these commands.
local look = require("./look")

local focus = {}

function focus.button(text: string, command: string, panel: string?)
    return ui.stack{ grow = 1, h = 28, radius = 7, fill = "foreground/0.06", hover = look.hover,
        onClick = function()
            omniwm.invokeFlexCommand(command)
            if panel then
                omniwm.run("shell toggle " .. panel) -- close the panel this button is in
            end
        end,
        look.text{ text = text, size = 13 } }
end

return table.freeze(focus)
