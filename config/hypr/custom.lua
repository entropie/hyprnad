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
        hl.on("hyprland.start", function()
            hl.exec_cmd("uwsm-app -s s -t service -- kando")
        end)

        hl.config({
            plugin = {
                hyprgrass = {
                    resize_on_border_long_press = false,
                    -- Let Hyprland finish native workspace swipes on touch-up.
                    debug = { send_cancel = false },
                },
            },
        })

        hl.plugin.hyprgrass.bind({
            pattern = { kind = "edge", origin = "d", direction = "u", fingers = 1 },
            action = hl.dsp.exec_cmd("kando --trigger hyprnad-launcher"),
        })
    end
end
