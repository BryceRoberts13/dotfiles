-- The bar's look: OmniWM's own, plus the font from ~/.config/theme and popouts in the theme's colors.
local theme = require("./theme-font")

return require("./skin")({
    text = function(props)
        if props.color == nil and props.role == "secondary" then
            props.color = "secondaryForeground"
        end
        props.role = nil
        props.font = props.font or theme.font
        return ui.text(props)
    end,
    panel = function(_, props)
        props.pad = props.pad or 14
        props.gap = props.gap or 12
        props.radius = 14
        props.material = "clear"
        props.fill = "background"
        props.border = "border"
        props.borderWidth = 1
        props.center = false
        return ui.column(props)
    end,
    commandPalettePanel = function(_, props)
        props.radius = 28
        props.material = "glass"
        props.center = false
        return ui.column(props)
    end,
})
