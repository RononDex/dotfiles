--------------------------
-- Custom config
--------------------------
hl.config({
	xwayland = {
		force_zero_scaling = true,
	},
})
--------------------------
-- Custom envs
--------------------------
hl.env("PATH", os.getenv("PATH") .. ":" .. os.getenv("GOPATH") .. "/bin");

--------------------------
-- Custom Autostarts
--------------------------
hl.on("hyprland.start", function()
	hl.exec_cmd("protonmail-bridge --no-window")
end)

--------------------------
-- Monitors config
--------------------------
hl.monitor({
	output = "eDP-1",
	mode = "2880x1920@120",
	position = "0x0",
	scale = 1.5,
})
