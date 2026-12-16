extends SceneTree

const PATTERN := [
	"................",
	"......CCCC......",
	"......CCCC......",
	".....OOOOOO.....",
	".....OMHHMO.....",
	".....OMHHMO.....",
	".....OOOOOO.....",
	"....OMMMMMMO....",
	"...OMLLMMMMSO...",
	"...OMLMMMMMSO...",
	"...OMMMMMMMSO...",
	"...OMMMMMMMSO...",
	"...OMMMMMMMSO...",
	"....OMMMMMSO....",
	".....OOOOOO.....",
	"................",
]

const PALETTES := {
	"potion_red": {
		"O": Color("#2b1713"),
		"C": Color("#b58a58"),
		"M": Color("#c94d36"),
		"H": Color("#de7651"),
		"L": Color("#ffad68"),
		"S": Color("#8f2d25"),
	},
	"potion_blue": {
		"O": Color("#111d2e"),
		"C": Color("#a88c65"),
		"M": Color("#347fc4"),
		"H": Color("#67aee8"),
		"L": Color("#9ad8ff"),
		"S": Color("#1f4a75"),
	},
}


func _init() -> void:
	for row in PATTERN:
		assert(str(row).length() == 16, "consumable icon row must be 16 pixels")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://graphics/items"))
	for icon_name in PALETTES:
		var palette: Dictionary = PALETTES[icon_name]
		var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		for y in 16:
			var row := str(PATTERN[y])
			for x in 16:
				var key := row.substr(x, 1)
				if palette.has(key):
					image.set_pixel(x, y, palette[key])
		var output := "res://graphics/items/%s.png" % str(icon_name)
		var result := image.save_png(ProjectSettings.globalize_path(output))
		if result != OK:
			push_error("无法生成 %s: %s" % [output, error_string(result)])
			quit(1)
			return
		print("CONSUMABLE_ICON_OK ", output)
	quit()
