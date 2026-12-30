return {
    "nvim-neo-tree/neo-tree.nvim",
    cmd = "Neotree",
    window = { width = 10 },
    branch = "v3.x",
    dependencies = {
        "nvim-lua/plenary.nvim",
        "nvim-tree/nvim-web-devicons",
        "MunifTanjim/nui.nvim",
    },
    config = function()
        local function dynamic_width()
            local max_width = 40  -- Maximum width for the Neo-tree window
            local min_width = 20  -- Minimum width for the Neo-tree window
            local total_width = vim.o.columns
            local desired_width = math.floor(total_width * 0.2)  -- 20% of the total width

            -- Ensure the width is within the min and max bounds
            if desired_width > max_width then
                return max_width
            elseif desired_width < min_width then
                return min_width
            else
                return desired_width
            end
        end

        require('neo-tree').setup({
            window = {
                width = dynamic_width,  -- Set the dynamic width function
            },
        })
    end
}
