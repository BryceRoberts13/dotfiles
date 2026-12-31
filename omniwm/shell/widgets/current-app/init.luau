-- The app you're in, right after the Apple logo. Click it for its menus.
-- While Option+I hides the spaces, File, Edit and the rest sit next to it; ../../../init.luau supplies
-- them. Each sits where macOS would put it, because the real menu opens there.
local look = require("../lib/look")

local START = 38 -- where this widget begins, right after the Apple logo

type Menu = { x: number, w: number, title: string }

local function menusOf(ctx: Context): { Menu }
    local lines = string.split(ctx.data.vars.menus or "", "\n")
    local app = ctx.data.menuApp
    if ctx.data.vars.spaces ~= "hidden" or not app or tonumber(lines[1]) ~= app.pid then
        return {} -- still the previous app's
    end
    local menus: { Menu } = {}
    for index = 2, #lines do
        local x, w, title = string.match(lines[index], "^(%d+)\t(%d+)\t(.+)$")
        local last = menus[#menus]
        if not x or (last and tonumber(x) :: number > last.x + last.w + 4) then
            break -- macOS moved the rest past the camera
        end
        menus[#menus + 1] = { x = tonumber(x) :: number, w = tonumber(w) :: number, title = title :: string }
    end
    return menus
end

function render(ctx: Context)
    local name = ctx.data.app
    if name == "" then
        return ui.box{ w = 0, h = 0 }
    end
    local menus = menusOf(ctx)
    local label = look.text{ text = name, size = 13, weight = "bold" }
    if #menus < 2 then
        return look.bar(ctx, { onClick = "menu app", gap = 8, label })
    end
    local height = ctx.data.bar.style.height - 4
    local row: Props = { gap = 0, h = height }
    for index, menu in menus do
        local open = function()
            omniwm.invokeFlexCommand("Open menu " .. index)
        end
        if index == 1 then
            row[1] = look.bar(ctx, { onClick = open, w = menus[2].x - START, label, ui.box{ grow = 1, h = 1 } })
        else
            local following = menus[index + 1]
            row[index] = ui.stack{ key = menu.title, w = if following then following.x - menu.x else menu.w, h = height,
                radius = 6, hover = look.hover, onClick = open,
                look.text{ text = menu.title, size = 13 } }
        end
    end
    return ui.row(row)
end
