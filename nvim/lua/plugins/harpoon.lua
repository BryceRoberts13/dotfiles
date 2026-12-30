return {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
        local harpoon = require("harpoon")
        harpoon:setup()

        local function toggle_menu()
            local ok, err = pcall(function()
                harpoon.ui:toggle_quick_menu(harpoon:list())
            end)
            if not ok and vim.notify then
                vim.notify("Harpoon menu: " .. tostring(err), vim.log.levels.ERROR)
            end
        end

        vim.api.nvim_create_user_command("HarpoonMenu", toggle_menu, { desc = "Toggle Harpoon quick menu" })

        vim.keymap.set("n", "<leader>a", function() harpoon:list():add() end, { desc = "harpoon add" })
        vim.keymap.set("n", "<leader>e", toggle_menu, { desc = "harpoon menu" })
        vim.keymap.set("n", "<leader>1", function() harpoon:list():select(1) end, { desc = "harpoon 1" })
        vim.keymap.set("n", "<leader>2", function() harpoon:list():select(2) end, { desc = "harpoon 2" })
        vim.keymap.set("n", "<leader>3", function() harpoon:list():select(3) end, { desc = "harpoon 3" })
        vim.keymap.set("n", "<leader>4", function() harpoon:list():select(4) end, { desc = "harpoon 4" })

        vim.keymap.set("n", "<C-S-P>", function() harpoon:list():prev() end, { desc = "harpoon prev" })
        vim.keymap.set("n", "<C-S-N>", function() harpoon:list():next() end, { desc = "harpoon next" })
    end
}