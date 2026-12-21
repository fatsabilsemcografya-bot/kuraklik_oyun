class_name RealisticShaders
extends RefCounted

## Nano Banana 3 Pro Fotogerçekçi Doku ve Godot 4 Forward+ Shader Materyal Kütüphanesi

const TEX_NATURAL_EARTH := "res://assets/textures/world/tex_natural_earth.png"
const TEX_COBBLESTONE := "res://assets/textures/world/tex_cobblestone_road.png"
const TEX_TERRACOTTA := "res://assets/textures/world/tex_terracotta_roof.png"
const TEX_PLASTER := "res://assets/textures/world/tex_plaster_wall.png"
const TEX_WOOD := "res://assets/textures/world/tex_weathered_wood.png"
const TEX_FOLIAGE := "res://assets/textures/world/tex_olive_foliage.png"
const TEX_BARK := "res://assets/textures/world/tex_tree_bark.png"
const TEX_LINEN := "res://assets/textures/world/tex_linen_cloth.png"
const TEX_AWNING := "res://assets/textures/world/tex_woven_awning.png"
const TEX_ANCIENT_STONE := "res://assets/textures/world/tex_ancient_stone.png"
const TEX_FERTILE_SOIL := "res://assets/textures/world/tex_fertile_soil.png"

static var _terrain_shader: Shader
static var _water_shader: Shader
static var _tex_cache: Dictionary = {}


static func load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = GameData.load_texture_safe(path)
	_tex_cache[path] = t
	return t


static func make_triplanar_pbr(
	tex_path: String,
	tint: Color = Color.WHITE,
	scale_val: float = 0.45,
	rough: float = 0.86,
	metal: float = 0.0,
	world_triplanar: bool = false
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load_tex(tex_path)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = world_triplanar
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3(scale_val, scale_val, scale_val)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


static func get_wood_mat(tint: Color = Color(0.92, 0.86, 0.78), scale_val: float = 0.55) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_WOOD, tint, scale_val, 0.82, 0.0)


static func get_plaster_mat(tint: Color = Color(0.96, 0.93, 0.88), scale_val: float = 0.36) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_PLASTER, tint, scale_val, 0.88, 0.0)


static func get_roof_mat(tint: Color = Color(0.96, 0.88, 0.82), scale_val: float = 0.48) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_TERRACOTTA, tint, scale_val, 0.78, 0.0)


static func get_stone_mat(tint: Color = Color(0.92, 0.88, 0.82), scale_val: float = 0.42) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_ANCIENT_STONE, tint, scale_val, 0.88, 0.0)


static func get_cobble_mat(tint: Color = Color(0.94, 0.91, 0.86), scale_val: float = 0.34, world_space: bool = true) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_COBBLESTONE, tint, scale_val, 0.86, 0.0, world_space)


static func get_awning_mat(tint: Color = Color(0.98, 0.95, 0.90), scale_val: float = 0.62) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_AWNING, tint, scale_val, 0.84, 0.0)


static func get_bark_mat(tint: Color = Color(0.88, 0.82, 0.74), scale_val: float = 0.85) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_BARK, tint, scale_val, 0.92, 0.0)


static func get_foliage_mat(tint: Color = Color(0.92, 0.96, 0.88), scale_val: float = 0.65) -> StandardMaterial3D:
	var m := make_triplanar_pbr(TEX_FOLIAGE, tint, scale_val, 0.82, 0.0)
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.65
	return m


static func get_cloth_mat(tint: Color = Color(0.90, 0.86, 0.78), scale_val: float = 1.85) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_LINEN, tint, scale_val, 0.86, 0.0)


static func get_fertile_soil_mat(tint: Color = Color(0.76, 0.68, 0.56), scale_val: float = 0.45) -> StandardMaterial3D:
	return make_triplanar_pbr(TEX_FERTILE_SOIL, tint, scale_val, 0.92, 0.0)


static func get_metal_mat(col: Color = Color(0.72, 0.54, 0.28), rough: float = 0.36, metal: float = 0.82) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func create_terrain_material(
	dry_tint: Color = Color(0.94, 0.90, 0.82),
	is_coastal: bool = false
) -> ShaderMaterial:
	if _terrain_shader == null:
		_terrain_shader = Shader.new()
		_terrain_shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_dry : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_fertile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 dry_tint : source_color = vec3(0.94, 0.90, 0.84);
uniform vec3 fertile_tint : source_color = vec3(0.62, 0.72, 0.48);
uniform vec3 rock_tint : source_color = vec3(0.72, 0.69, 0.64);
uniform vec3 sand_tint : source_color = vec3(0.88, 0.82, 0.68);
uniform float irrigation_level : hint_range(0.0, 1.0) = 0.0;
uniform float coastal_mode : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_pos;
varying vec3 world_norm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = p * 2.03 + vec2(17.1, 31.7);
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	// Çift ölçekli UV karışımı: doku tekrarını (tiling) %100 ortadan kaldırır
	vec2 uv_near = world_pos.xz * 0.16;
	vec2 uv_far = world_pos.xz * 0.041 + vec2(0.37, 0.61);

	float macro_n = fbm(world_pos.xz * 0.038);
	float micro_n = fbm(world_pos.xz * 0.22);

	vec3 c_dry = mix(texture(tex_dry, uv_near).rgb, texture(tex_dry, uv_far).rgb, 0.45) * dry_tint;
	vec3 c_fert = mix(texture(tex_fertile, uv_near * 1.05).rgb, texture(tex_fertile, uv_far).rgb, 0.38) * fertile_tint;
	vec3 c_rock = mix(texture(tex_rock, uv_near * 0.75).rgb, texture(tex_rock, uv_far).rgb, 0.45) * rock_tint;

	// Yumuşak doğal yeşillik ve toprak geçişi
	float green_patch = smoothstep(0.45 - irrigation_level * 0.32, 0.80 - irrigation_level * 0.24, macro_n);
	vec3 base_soil = mix(c_dry, c_fert, clamp(green_patch * (0.28 + irrigation_level * 0.72), 0.0, 1.0));

	// Eğimli tepeler doğal kireçtaşı kayalığa dönüşür
	float slope = 1.0 - clamp(world_norm.y, 0.0, 1.0);
	float rock_mask = smoothstep(0.16, 0.38, slope) + smoothstep(2.6, 6.2, world_pos.y) * 0.68;
	rock_mask = clamp(rock_mask + (micro_n - 0.5) * 0.14, 0.0, 1.0);
	vec3 col = mix(base_soil, c_rock, rock_mask);

	// Kıyı haritalarında doğal geniş kumsal ve ıslak sahil şeridi (-52m .. -64m)
	float beach_mask = 0.0;
	if (coastal_mode > 0.5) {
		beach_mask = smoothstep(-46.0, -58.0, world_pos.x) * (1.0 - rock_mask * 0.5);
		float wet_sand = smoothstep(-57.0, -63.0, world_pos.x);
		vec3 sand_col = mix(c_dry * sand_tint * 1.08, c_dry * sand_tint * 0.68, wet_sand);
		col = mix(col, sand_col, clamp(beach_mask, 0.0, 1.0));
	}

	col *= mix(0.92, 1.06, macro_n);

	float h0 = fbm(world_pos.xz * 0.75);
	float hx = fbm((world_pos.xz + vec2(0.14, 0.0)) * 0.75);
	float hz = fbm((world_pos.xz + vec2(0.0, 0.14)) * 0.75);
	vec3 bump = normalize(vec3((h0 - hx) * 1.1, 1.0, (h0 - hz) * 1.1));
	NORMAL_MAP = bump * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.35, 0.85, rock_mask);

	ALBEDO = col;
	ROUGHNESS = clamp(0.93 - beach_mask * 0.26, 0.48, 0.97);
	SPECULAR = mix(0.14, 0.38, beach_mask);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _terrain_shader
	mat.set_shader_parameter("tex_dry", load_tex(TEX_NATURAL_EARTH))
	mat.set_shader_parameter("tex_fertile", load_tex(TEX_FERTILE_SOIL))
	mat.set_shader_parameter("tex_rock", load_tex(TEX_ANCIENT_STONE))
	mat.set_shader_parameter("dry_tint", dry_tint.lerp(Color(0.95, 0.91, 0.84), 0.55))
	mat.set_shader_parameter("coastal_mode", 1.0 if is_coastal else 0.0)
	return mat


static func create_water_material(deep_col: Color = Color(0.05, 0.24, 0.36), shallow_col: Color = Color(0.13, 0.48, 0.58)) -> ShaderMaterial:
	if _water_shader == null:
		_water_shader = Shader.new()
		_water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.05, 0.24, 0.36);
uniform vec3 shallow_color : source_color = vec3(0.13, 0.48, 0.58);
uniform vec3 foam_color : source_color = vec3(0.86, 0.93, 0.96);
uniform float wave_speed = 0.55;
uniform float wave_height = 0.04;

varying vec3 w_pos;

float wave_fn(vec2 p, float t) {
	float w = sin(p.x * 0.80 + t * 1.45) * 0.45;
	w += cos(p.y * 0.68 - t * 1.25) * 0.35;
	w += sin((p.x + p.y) * 1.25 + t * 1.9) * 0.20;
	return w;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave_fn(wp.xz, TIME * wave_speed) * wave_height;
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed;
	float h0 = wave_fn(w_pos.xz * 1.7, t);
	float hx = wave_fn((w_pos.xz + vec2(0.18, 0.0)) * 1.7, t);
	float hz = wave_fn((w_pos.xz + vec2(0.0, 0.18)) * 1.7, t);

	vec3 n_map = normalize(vec3((h0 - hx) * 1.4, 1.0, (h0 - hz) * 1.4));
	NORMAL_MAP = n_map * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.55;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.4);
	float ripple_mix = clamp(h0 * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(deep_color, shallow_color, ripple_mix * 0.55 + fresnel * 0.40);
	float crest = smoothstep(0.68, 0.96, h0);
	col = mix(col, foam_color, crest * 0.25 + fresnel * 0.12);

	ALBEDO = col;
	ROUGHNESS = mix(0.08, 0.18, crest);
	METALLIC = 0.12;
	SPECULAR = 0.72;
	ALPHA = clamp(0.88 + fresnel * 0.10, 0.84, 0.98);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _water_shader
	mat.set_shader_parameter("deep_color", deep_col)
	mat.set_shader_parameter("shallow_color", shallow_col)
	return mat
