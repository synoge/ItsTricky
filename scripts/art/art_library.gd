extends Node
## Runtime art loader — works even before editor import (.import) exists.

const PATH_SNOW := "res://assets/world/tex_snow.jpg"
const PATH_ICE := "res://assets/world/tex_ice.jpg"
const PATH_ROCK := "res://assets/world/tex_rock.jpg"
const PATH_METAL := "res://assets/world/tex_metal_rail.jpg"
const PATH_NEON_PINK := "res://assets/world/tex_neon_pink.jpg"
const PATH_NEON_CYAN := "res://assets/world/tex_neon_cyan.jpg"
const PATH_SKY := "res://assets/sky/sky_sunset.jpg"
const PATH_LOGO := "res://assets/ui/logo_mark.jpg"
const PATH_PANEL := "res://assets/ui/panel_chrome.jpg"
const PATH_KEYART := "res://assets/style/style_anchor_keyart.jpg"

const CHAR_CARDS := {
	&"kai": "res://assets/characters/kai_card.png",
	&"nova": "res://assets/characters/nova_card.png",
	&"rex": "res://assets/characters/rex_card.png",
}

var _tex_cache: Dictionary = {}
var _mat_cache: Dictionary = {}


func tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D

	# Prefer resource load when Godot has imported the file
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			_tex_cache[path] = res
			return res as Texture2D

	# Runtime load from disk (first run / headless without .import)
	if FileAccess.file_exists(path):
		var img := Image.new()
		var err := img.load(path)
		if err == OK:
			# Ensure alpha-capable formats keep transparency
			var tex2d := ImageTexture.create_from_image(img)
			_tex_cache[path] = tex2d
			return tex2d

	push_warning("ArtLibrary missing: %s" % path)
	return null


func character_card(id: StringName) -> Texture2D:
	var path: String = CHAR_CARDS.get(id, CHAR_CARDS[&"kai"])
	return tex(path)


func mat_world(kind: StringName, uv_scale: float = 2.5) -> StandardMaterial3D:
	var key := "%s_%.2f" % [String(kind), uv_scale]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D

	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)

	match kind:
		&"snow":
			m.albedo_texture = tex(PATH_SNOW)
			m.albedo_color = Color(0.95, 0.97, 1.0)
			m.roughness = 0.88
			m.metallic = 0.0
		&"ice":
			m.albedo_texture = tex(PATH_ICE)
			m.albedo_color = Color(0.75, 0.9, 1.0)
			m.roughness = 0.18
			m.metallic = 0.25
			m.emission_enabled = true
			m.emission = Color(0.25, 0.55, 0.9)
			m.emission_energy_multiplier = 0.35
		&"rock":
			m.albedo_texture = tex(PATH_ROCK)
			m.roughness = 0.92
			m.metallic = 0.0
		&"metal":
			m.albedo_texture = tex(PATH_METAL)
			m.roughness = 0.28
			m.metallic = 0.92
		&"neon_pink":
			m.albedo_texture = tex(PATH_NEON_PINK)
			m.albedo_color = Color(1, 0.4, 0.7)
			m.roughness = 0.35
			m.emission_enabled = true
			m.emission_texture = tex(PATH_NEON_PINK)
			m.emission = Color(1.0, 0.2, 0.55)
			m.emission_energy_multiplier = 2.2
		&"neon_cyan":
			m.albedo_texture = tex(PATH_NEON_CYAN)
			m.albedo_color = Color(0.3, 1.0, 1.0)
			m.roughness = 0.3
			m.emission_enabled = true
			m.emission_texture = tex(PATH_NEON_CYAN)
			m.emission = Color(0.1, 0.9, 1.0)
			m.emission_energy_multiplier = 2.0
		_:
			m.albedo_color = Color(0.8, 0.8, 0.85)

	_mat_cache[key] = m
	return m


func mat_board(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color.darkened(0.55)
	m.metallic = 0.45
	m.roughness = 0.28
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 1.1
	return m


func apply_panorama_sky(env: Environment) -> void:
	if env == null:
		return
	var sky_tex := tex(PATH_SKY)
	if sky_tex == null:
		return
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = sky_tex
	pano.energy_multiplier = 1.15
	sky.sky_material = pano
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
