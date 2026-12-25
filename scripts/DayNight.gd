extends Node

## Gece-gündüz döngüsü: güneş ve ay doğar, batar; gökyüzü, sis ve yıldızlar değişir;
## akşam olunca pencereler ve fenerler yanar. Gündüz su daha hızlı, gece daha yavaş tükenir.

signal phase_changed(is_night: bool)

const EraArchitecture = preload("res://scripts/EraArchitecture.gd")

const DAY_SECONDS := 300.0   # oyundaki bir günün gerçek süresi
const START_HOUR := 8.0
const NIGHT_TOP := Color(0.015, 0.025, 0.075)
const NIGHT_HORIZON := Color(0.07, 0.10, 0.20)
const DUSK := Color(0.96, 0.44, 0.20)

var hour: float = START_HOUR
var day: int = 1
var is_night: bool = false
var day_top := Color(0.26, 0.44, 0.68)
var day_horizon := Color(0.88, 0.78, 0.60)
var sun_color := Color(1.0, 0.94, 0.84)

var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var lamps: Array[OmniLight3D] = []
var refresh_timer: float = 0.0


func bind(environment: Environment, sky_material: ProceduralSkyMaterial, light: DirectionalLight3D) -> void:
	env = environment
	sky_mat = sky_material
	sun = light
	# Yıldızlar: siyah zemin üstüne küçük noktalar; yalnız gece görünür
	var img := Image.create(1024, 512, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	for _i in range(900):
		var b := rng.randf_range(0.35, 1.0)
		img.set_pixel(rng.randi_range(0, 1023), rng.randi_range(0, 300), Color(b, b, b * rng.randf_range(0.85, 1.0), 1))
	sky_mat.sky_cover = ImageTexture.create_from_image(img)
	sky_mat.sky_cover_modulate = Color(0, 0, 0, 1)
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64


func start_day(top: Color, horizon: Color, sun_col: Color) -> void:
	day_top = top.lerp(Color(0.34, 0.54, 0.78), 0.35) # tozlu sarı gök bütün renkleri yutmasın
	day_horizon = horizon.lerp(Color(0.86, 0.86, 0.84), 0.30)
	sun_color = sun_col
	hour = START_HOUR
	day = 1
	is_night = false
	lamps.clear()
	apply()


## Meydanlara asılan ve yalnız gece yanan fener
func add_lamp(parent: Node3D, pos: Vector3, reach: float = 15.0) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.72, 0.38)
	l.omni_range = reach
	l.omni_attenuation = 1.1
	l.light_energy = 0.0
	l.visible = false
	parent.add_child(l)
	lamps.append(l)


func advance(delta: float) -> void:
	hour += delta * 24.0 / DAY_SECONDS
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	refresh_timer -= delta
	if refresh_timer <= 0.0: # Gökyüzünü her karede yenilemek yavaştır
		refresh_timer = 0.2
		apply()


## 0 = tam gece, 1 = tam gündüz
func daylight() -> float:
	return smoothstep(-0.32, 0.34, sin((hour - 6.0) / 12.0 * PI))


func drain_factor() -> float:
	return lerpf(0.75, 1.12, daylight())


func clock_text() -> String:
	var minutes := int(hour * 60.0)
	return "%s %d. Gün %02d:%02d" % ["🌙" if is_night else "☀", day, minutes / 60, (minutes % 60) / 10 * 10]


func apply() -> void:
	if env == null:
		return
	var elev := sin((hour - 6.0) / 12.0 * PI)
	var d := daylight()
	var dusk := clampf(1.0 - absf(elev - 0.06) / 0.30, 0.0, 1.0)

	sky_mat.sky_top_color = NIGHT_TOP.lerp(day_top, d)
	var horizon := NIGHT_HORIZON.lerp(day_horizon, d).lerp(DUSK, dusk * 0.62)
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = horizon.darkened(0.18)
	sky_mat.ground_bottom_color = Color(0.30, 0.24, 0.16) * lerpf(0.12, 1.0, d)
	var star := pow(1.0 - d, 2.0)
	sky_mat.sky_cover_modulate = Color(star, star, star, 1.0)
	env.fog_light_color = horizon
	env.fog_light_energy = lerpf(0.35, 0.92, d)
	env.ambient_light_energy = lerpf(1.9, 0.78, d)

	# Güneş doğudan batıya gezer; batınca aynı ışık ay ışığına dönüşür
	var over := elev > -0.04
	var t := (hour - 6.0) / 12.0 if over else fposmod(hour - 18.0, 24.0) / 12.0
	var height := sin(clampf(t, 0.02, 0.98) * PI)
	sun.rotation_degrees = Vector3(-lerpf(6.0, 58.0, height), lerpf(100.0, -40.0, t), 0.0)
	if over:
		sun.light_color = sun_color.lerp(Color(1.0, 0.55, 0.28), dusk * 0.75)
		sun.light_energy = 1.24 * smoothstep(-0.05, 0.28, elev)
	else:
		sun.light_color = Color(0.56, 0.68, 1.0)
		sun.light_energy = 0.60 * smoothstep(0.04, 0.30, -elev)

	var glow := 1.0 - smoothstep(0.15, 0.75, d)
	for l in lamps:
		if is_instance_valid(l):
			l.visible = glow > 0.02
			l.light_energy = 2.6 * glow
	EraArchitecture.set_window_glow(glow)

	var night_now := d < 0.35
	if night_now != is_night:
		is_night = night_now
		phase_changed.emit(is_night)
