hl.device({
    name = "ydotoold-virtual-device",
    kb_file = "",
    kb_layout = "us",
    kb_variant = "basic",
})

hl.on("hyprland.start", function()
   hl.exec_cmd("hyprctl plugin load /run/current-system/sw/lib/libhyprgamma.so")
end)

local hyprgrass_path = "/run/current-system/sw/lib/libhyprgrass.so"
local hyprgrass_file = io.open(hyprgrass_path, "r")
if hyprgrass_file then
    hyprgrass_file:close()
    hl.plugin.load(hyprgrass_path)
    if hl.plugin.hyprgrass then
        hl.config({
            plugin = {
                hyprgrass = { resize_on_border_long_press = false },
            },
        })
    end
end
