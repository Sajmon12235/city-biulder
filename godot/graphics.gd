# Ustawienia grafiki: trzy tryby, zapamiętywane w telefonie
extends RefCounted

const FILE := "user://ustawienia.cfg"
const NAMES := ["Niska", "Średnia", "Wysoka"]
const INFO := ["Najpłynniej i oszczędza baterię: bez cieni, chmur i pieszych, mniej szczegółów, 30 klatek.",
	"Kompromis: prostsze cienie, mniej deszczu i śniegu, lekko niższa rozdzielczość.",
	"Pełny obraz: ostre cienie, wygładzone krawędzie, wszystkie efekty."]
const PRESETS := [
	{"scale":0.65, "msaa":Viewport.MSAA_DISABLED, "shadows":false, "shadow_size":512, "drops":0.25, "clouds":false, "life":false, "fps":30},
	{"scale":0.85, "msaa":Viewport.MSAA_DISABLED, "shadows":true, "shadow_size":1024, "drops":0.5, "clouds":true, "life":true, "fps":60},
	{"scale":1.0, "msaa":Viewport.MSAA_2X, "shadows":true, "shadow_size":2048, "drops":1.0, "clouds":true, "life":true, "fps":0}]

var level := 2

func load_level() -> void:
	var c := ConfigFile.new()
	if c.load(FILE) == OK: level = clampi(int(c.get_value("grafika", "poziom", 2)), 0, 2)

func save_level() -> void:
	var c := ConfigFile.new()
	c.set_value("grafika", "poziom", level)
	c.save(FILE)

func apply(main: Node3D) -> void:
	var p: Dictionary = PRESETS[level]
	var view := main.get_viewport()
	view.scaling_3d_scale = p.scale
	view.msaa_3d = p.msaa
	main.sun.shadow_enabled = p.shadows
	RenderingServer.directional_shadow_atlas_set_size(p.shadow_size, true)
	Engine.max_fps = p.fps
	main.weather.drop_share = p.drops
	main.weather.clouds_on = p.clouds
	main.world.life_on = p.life
	main.world.life.birds.visible = p.life
	main.world.life.boats.visible = p.life
	main.world.life.yachts.visible = p.life
