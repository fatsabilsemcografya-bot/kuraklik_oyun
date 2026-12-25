extends RefCounted

## 12 şehrin döneme özgü mimarisi: ev tipleri, anıt yapı, iş sahası, yol, bitki örtüsü ve sokak eşyaları.
## Yapılar parça parça tanımlanır (Kit), aynı malzemeli parçalar tek modelde birleştirilir ve MultiMesh ile çoğaltılır.
## Tarihsel dayanaklar README'deki "Mimari kaynaklar" bölümündedir.

const RealisticShaders = preload("res://scripts/RealisticShaders.gd")

const LAYER_SMALL := 4 # bkz. ObstacleBuilder


## Tek yapının parça listesi. Ön cephe -Z yönüne bakar, zemin y = 0'dır.
class Kit:
	var tools: Dictionary = {}
	var solids: Array = [] # [boyut, merkez]

	func add(mat: String, mesh: Mesh, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
		if not tools.has(mat):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[mat] = st
		var b := Basis.from_euler(rot * (PI / 180.0)).scaled_local(scl)
		tools[mat].append_from(mesh, 0, Transform3D(b, pos))

	func box(mat: String, x: float, y: float, z: float, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
		var m := BoxMesh.new()
		m.size = Vector3(x, y, z)
		add(mat, m, pos, rot)

	func cyl(mat: String, r_top: float, r_bot: float, h: float, pos: Vector3, rot: Vector3 = Vector3.ZERO, sides: int = 14) -> void:
		var m := CylinderMesh.new()
		m.top_radius = r_top
		m.bottom_radius = r_bot
		m.height = h
		m.radial_segments = sides
		m.rings = 1
		add(mat, m, pos, rot)

	func roof(mat: String, x: float, y: float, z: float, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> void:
		var m := PrismMesh.new()
		m.size = Vector3(x, y, z)
		add(mat, m, pos, rot)

	## Dört yana eğimli (kırma) çatı
	func hip(mat: String, x: float, y: float, z: float, pos: Vector3) -> void:
		var m := CylinderMesh.new()
		m.top_radius = 0.16
		m.bottom_radius = 0.7071
		m.height = 1.0
		m.radial_segments = 4
		m.rings = 1
		add(mat, _turned(m), pos, Vector3.ZERO, Vector3(x, y, z))

	func _turned(m: Mesh) -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(m, 0, Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3.ZERO))
		return st.commit()

	func ball(mat: String, r: float, h: float, pos: Vector3, scl: Vector3 = Vector3.ONE, half: bool = false) -> void:
		var m := SphereMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 18
		m.rings = 9
		m.is_hemisphere = half
		add(mat, m, pos, Vector3.ZERO, scl)

	func solid(x: float, y: float, z: float, pos: Vector3) -> void:
		solids.append([Vector3(x, y, z), pos])

	## Kemerli pencere / kapı (ön cephe)
	func arch(mat: String, w: float, h: float, pos: Vector3, depth: float = 0.14) -> void:
		box(mat, w, h, depth, pos)
		cyl(mat, w * 0.5, w * 0.5, depth, pos + Vector3(0.0, h * 0.5, 0.0), Vector3(90.0, 0.0, 0.0), 16)

	func crenels(mat: String, x: float, z: float, y: float, s: float = 0.55) -> void:
		var nx := int(x / (s * 2.0))
		for i in range(nx + 1):
			var px := lerpf(-x * 0.5 + s * 0.5, x * 0.5 - s * 0.5, float(i) / float(nx))
			for sz in [-0.5, 0.5]:
				box(mat, s, s, 0.3, Vector3(px, y + s * 0.5, sz * (z - 0.3)))
		var nz := int(z / (s * 2.0))
		for i in range(1, nz):
			var pz := lerpf(-z * 0.5, z * 0.5, float(i) / float(nz))
			for sx in [-0.5, 0.5]:
				box(mat, 0.3, s, s, Vector3(sx * (x - 0.3), y + s * 0.5, pz))

	func build(mats: Dictionary) -> ArrayMesh:
		var out := ArrayMesh.new()
		for k in tools:
			tools[k].set_material(mats[k])
			tools[k].commit(out)
		return out


static var window_mats: Array[StandardMaterial3D] = []


## Gece evlerin pencereleri sıcak ışıkla yanar (0 = kapalı, 1 = tam)
static func set_window_glow(amount: float) -> void:
	for m in window_mats:
		m.emission_energy_multiplier = amount * 1.5


static func _lit(mats: Dictionary) -> Dictionary:
	var out := mats.duplicate()
	for k in ["dark", "glass"]:
		var m: StandardMaterial3D = (mats[k] as StandardMaterial3D).duplicate()
		m.emission_enabled = true
		m.emission = Color(1.0, 0.66, 0.30)
		m.emission_energy_multiplier = 0.0
		window_mats.append(m)
		out[k] = m
	return out


# =============================================================================
# DÖNEM PALETİ
# =============================================================================
static func get_look(theme: String) -> Dictionary:
	# ground: zemin, stone: ortak taş rengi, road: yol türü, tree: ağaç türü, row: bulvar dizisi
	match theme:
		"ionian_coast": return {"ground": Color(0.80, 0.72, 0.56), "stone": Color(0.95, 0.93, 0.88), "road": "cobble", "tree": "olive", "row": "cypress"}
		"urartian_quarry": return {"ground": Color(0.62, 0.60, 0.60), "stone": Color(0.50, 0.47, 0.45), "road": "dark", "tree": "poplar", "row": "stele"}
		"hittite_palace": return {"ground": Color(0.80, 0.76, 0.66), "stone": Color(0.78, 0.70, 0.58), "road": "dirt", "tree": "oak", "row": "torch"}
		"seljuk_caravanserai": return {"ground": Color(0.92, 0.86, 0.74), "stone": Color(0.90, 0.80, 0.62), "road": "cobble", "tree": "poplar", "row": "poplar"}
		"maya_pyramid": return {"ground": Color(0.42, 0.52, 0.28), "stone": Color(0.82, 0.80, 0.72), "road": "sacbe", "tree": "jungle", "row": "palm"}
		"andalusian_noria": return {"ground": Color(0.80, 0.74, 0.60), "stone": Color(0.88, 0.76, 0.58), "road": "cobble", "tree": "orange", "row": "orange"}
		"ottoman_divan": return {"ground": Color(0.62, 0.66, 0.50), "stone": Color(0.80, 0.78, 0.74), "road": "cobble", "tree": "oak", "row": "cypress"}
		"anatolian_farm": return {"ground": Color(0.96, 0.84, 0.54), "stone": Color(0.76, 0.68, 0.56), "road": "dirt", "tree": "poplar", "row": "fence"}
		"rail_station_1877": return {"ground": Color(0.62, 0.60, 0.56), "stone": Color(0.68, 0.64, 0.60), "road": "gravel", "tree": "oak", "row": "telegraph"}
		"modern_dam": return {"ground": Color(0.52, 0.60, 0.50), "stone": Color(0.80, 0.81, 0.82), "road": "asphalt", "tree": "street", "row": "led"}
		"regenerative_biofarm": return {"ground": Color(0.44, 0.54, 0.30), "stone": Color(0.84, 0.82, 0.74), "road": "path", "tree": "orange", "row": "solar_lamp"}
		_: return {"ground": Color(0.90, 0.92, 0.88), "stone": Color(0.90, 0.92, 0.94), "road": "asphalt", "tree": "palm", "row": "led"}


static func road_material(theme: String) -> Material:
	match get_look(theme)["road"]:
		"asphalt": return _flat(Color(0.20, 0.21, 0.23), 0.92)
		"dark": return RealisticShaders.get_cobble_mat(Color(0.56, 0.53, 0.52), 0.30, true)
		"dirt": return RealisticShaders.get_fertile_soil_mat(Color(0.94, 0.82, 0.62), 0.30)
		"gravel": return RealisticShaders.get_fertile_soil_mat(Color(0.78, 0.76, 0.74), 0.55)
		"sacbe": return RealisticShaders.get_plaster_mat(Color(0.98, 0.96, 0.88), 0.25)
		"path": return RealisticShaders.get_wood_mat(Color(0.86, 0.74, 0.58), 0.40)
		_: return RealisticShaders.get_cobble_mat(Color(0.93, 0.90, 0.84), 0.34, true)


static func _flat(col: Color, rough: float = 0.8, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit
	return m


static func _mats(theme: String) -> Dictionary:
	var look := get_look(theme)
	var glass := _flat(Color(0.22, 0.42, 0.56), 0.12, 0.35)
	var clear := _flat(Color(0.62, 0.90, 0.80, 0.38), 0.1)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m := {
		"stone": RealisticShaders.get_stone_mat(look["stone"], 0.40),
		"wall": RealisticShaders.get_plaster_mat(Color(0.96, 0.94, 0.88), 0.35),
		"wall2": RealisticShaders.get_plaster_mat(Color(0.90, 0.82, 0.68), 0.35),
		"roof": RealisticShaders.get_roof_mat(Color(0.95, 0.62, 0.46), 0.45),
		"wood": RealisticShaders.get_wood_mat(Color(0.62, 0.46, 0.32), 0.60),
		"dark": _flat(Color(0.10, 0.08, 0.07), 0.9),
		"accent": _flat(Color(0.14, 0.40, 0.66), 0.6),
		"white": _flat(Color(0.95, 0.95, 0.93), 0.6),
		"straw": RealisticShaders.get_cloth_mat(Color(0.86, 0.70, 0.36), 1.4),
		"leaf": RealisticShaders.get_foliage_mat(Color(0.56, 0.78, 0.40), 0.70),
		"leaf2": RealisticShaders.get_foliage_mat(Color(0.40, 0.58, 0.36), 0.80),
		"bark": RealisticShaders.get_bark_mat(Color(0.80, 0.70, 0.58), 0.90),
		"fruit": _flat(Color(1.0, 0.52, 0.08), 0.5),
		"metal": RealisticShaders.get_metal_mat(Color(0.46, 0.50, 0.55), 0.40, 0.75),
		"solar": _flat(Color(0.05, 0.10, 0.28), 0.18, 0.5),
		"glass": glass, "clear": clear,
		"water": _flat(Color(0.16, 0.50, 0.66), 0.08, 0.1),
		"glow": _flat(Color(1.0, 0.76, 0.34), 0.4, 0.0, 1.6)
	}
	match theme:
		"urartian_quarry":
			m["wall"] = RealisticShaders.get_plaster_mat(Color(0.72, 0.54, 0.40), 0.35) # bazalt üstüne kerpiç
			m["accent"] = _flat(Color(0.66, 0.42, 0.14), 0.35, 0.7)
		"hittite_palace":
			m["wall"] = RealisticShaders.get_plaster_mat(Color(0.86, 0.68, 0.48), 0.35)
			m["accent"] = _flat(Color(0.62, 0.16, 0.12), 0.7)
		"seljuk_caravanserai":
			m["wall"] = RealisticShaders.get_stone_mat(Color(0.94, 0.84, 0.66), 0.38)
			m["accent"] = _flat(Color(0.05, 0.56, 0.62), 0.35)
		"maya_pyramid":
			m["wall"] = RealisticShaders.get_plaster_mat(Color(0.80, 0.62, 0.42), 0.40) # dal örgü ve çamur sıva
			m["accent"] = _flat(Color(0.70, 0.17, 0.11), 0.7)
		"andalusian_noria":
			m["wall"] = RealisticShaders.get_plaster_mat(Color(1.0, 0.98, 0.94), 0.35)
			m["accent"] = _flat(Color(0.72, 0.22, 0.14), 0.7)
		"ottoman_divan":
			m["wall"] = RealisticShaders.get_plaster_mat(Color(0.94, 0.78, 0.52), 0.35)
			m["wall2"] = RealisticShaders.get_plaster_mat(Color(0.80, 0.50, 0.44), 0.35)
			m["accent"] = _flat(Color(0.42, 0.48, 0.54), 0.45, 0.4) # kurşun kubbe
		"anatolian_farm":
			m["wall"] = RealisticShaders.get_fertile_soil_mat(Color(1.0, 0.86, 0.66), 0.55) # kerpiç
			m["accent"] = _flat(Color(0.24, 0.48, 0.60), 0.8)
		"rail_station_1877":
			m["wall"] = RealisticShaders.get_plaster_mat(Color(0.72, 0.34, 0.26), 0.60) # tuğla
			m["accent"] = _flat(Color(0.12, 0.26, 0.20), 0.5)
		"modern_dam":
			m["wall"] = _flat(Color(0.80, 0.82, 0.85), 0.55)
			m["accent"] = _flat(Color(0.92, 0.36, 0.14), 0.4, 0.2)
		"regenerative_biofarm":
			m["wall"] = RealisticShaders.get_plaster_mat(Color(0.92, 0.80, 0.60), 0.45)
			m["accent"] = _flat(Color(0.18, 0.56, 0.32), 0.6)
		"coastal_desalination":
			m["wall"] = _flat(Color(0.96, 0.97, 0.98), 0.35)
			m["accent"] = _flat(Color(0.06, 0.46, 0.78), 0.35)
	return m


# =============================================================================
# EV TİPLERİ (ilk tip aynı zamanda karakterin evidir)
# =============================================================================
static func house_kits(theme: String) -> Array:
	var a := Kit.new()
	var b := Kit.new()
	var c := Kit.new()
	match theme:
		"ionian_coast":
			# Taş temel, badanalı duvar, kiremit beşik çatı, sütunlu ön sundurma
			a.box("stone", 7.0, 0.5, 5.0, Vector3(0, 0.25, 0.3))
			a.box("wall", 6.6, 2.7, 3.6, Vector3(0, 1.8, 0.9))
			a.roof("roof", 7.4, 1.2, 5.4, Vector3(0, 3.8, 0.2))
			for x in [-3.0, -1.0, 1.0, 3.0]:
				a.cyl("white", 0.15, 0.19, 2.7, Vector3(x, 1.8, -1.8))
			a.box("accent", 1.0, 2.0, 0.1, Vector3(0, 1.5, -0.93))
			for x in [-2.1, 2.1]:
				a.box("dark", 0.7, 0.7, 0.1, Vector3(x, 2.1, -0.92))
			a.solid(7.0, 4.0, 5.0, Vector3(0, 2.0, 0.3))
			# Üst üste iki beyaz küp, dış merdiven, düz dam
			b.box("wall", 6.4, 3.0, 5.0, Vector3(0, 1.5, 0))
			b.box("wall", 3.6, 2.4, 3.6, Vector3(1.2, 4.2, 0.5))
			for i in range(6):
				b.box("stone", 0.9, 0.5 * float(i + 1), 0.6, Vector3(-3.6, 0.25 * float(i + 1), -1.9 + 0.6 * float(i)))
			b.box("accent", 1.0, 2.0, 0.1, Vector3(-0.8, 1.0, -2.52))
			for p in [Vector3(1.4, 1.9, -2.52), Vector3(0.6, 4.4, -1.32), Vector3(1.9, 4.4, -1.32)]:
				b.box("accent", 0.7, 0.8, 0.1, p)
			b.box("wood", 3.0, 0.1, 1.6, Vector3(0.2, 2.5, -3.2))
			for x in [-1.1, 1.5]:
				b.cyl("wood", 0.07, 0.07, 2.5, Vector3(x, 1.25, -3.8))
			b.solid(7.2, 5.4, 5.2, Vector3(-0.3, 2.7, 0))
		"urartian_quarry":
			# Koyu bazalt alt duvar, üstte kerpiç, dişli korkuluk, dışa taşan payandalar
			a.box("stone", 7.0, 1.7, 5.4, Vector3(0, 0.85, 0))
			a.box("wall", 6.7, 2.0, 5.1, Vector3(0, 2.7, 0))
			for x in [-3.0, 0.0, 3.0]:
				a.box("stone", 0.9, 3.9, 0.5, Vector3(x * 1.05, 1.95, 2.75))
			for x in [-3.15, 3.15]:
				a.box("stone", 0.9, 3.9, 0.5, Vector3(x, 1.95, -2.75))
			a.crenels("wall", 6.9, 5.3, 3.7)
			a.box("wood", 1.3, 2.2, 0.12, Vector3(0, 1.1, -2.74))
			for x in [-1.8, 1.8]:
				a.box("dark", 0.4, 1.0, 0.1, Vector3(x, 2.7, -2.57))
			a.solid(7.0, 4.2, 5.6, Vector3(0, 2.1, 0))
			# Dört köşe gözcü kulesi
			b.box("stone", 4.6, 3.0, 4.6, Vector3(0, 1.5, 0))
			b.box("wall", 4.2, 4.2, 4.2, Vector3(0, 5.1, 0))
			b.box("wood", 4.9, 0.25, 4.9, Vector3(0, 7.2, 0))
			b.crenels("wall", 4.9, 4.9, 7.3)
			b.box("wood", 1.1, 2.0, 0.1, Vector3(0, 1.0, -2.32))
			for y in [4.2, 5.9]:
				for x in [-1.0, 1.0]:
					b.box("dark", 0.4, 0.8, 0.1, Vector3(x, y, -2.12))
			b.solid(4.6, 7.2, 4.6, Vector3(0, 3.6, 0))
		"hittite_palace":
			# Taş temelli, ahşap hatıllı kerpiç ev; düz dam ve dam odası
			a.box("stone", 7.2, 0.8, 5.4, Vector3(0, 0.4, 0))
			a.box("wall", 6.9, 2.6, 5.1, Vector3(0, 2.1, 0))
			for y in [1.5, 2.6]:
				a.box("wood", 7.0, 0.18, 5.2, Vector3(0, y, 0))
			a.box("wall2", 7.3, 0.35, 5.5, Vector3(0, 3.55, 0))
			for i in range(7):
				a.cyl("wood", 0.1, 0.1, 6.1, Vector3(-3.0 + float(i), 3.3, 0), Vector3(90, 0, 0), 8)
			a.box("wall", 2.8, 1.9, 2.6, Vector3(1.8, 4.6, 0.9))
			a.box("wall2", 3.2, 0.25, 3.0, Vector3(1.8, 5.65, 0.9))
			for i in range(7):
				a.box("wall2", 0.8, 0.5 * float(i + 1), 0.6, Vector3(-3.95, 0.25 * float(i + 1), -1.8 + 0.6 * float(i)))
			a.box("accent", 1.2, 2.1, 0.12, Vector3(0, 1.4, -2.6))
			for x in [-2.2, 2.2]:
				a.box("dark", 0.6, 0.6, 0.1, Vector3(x, 2.1, -2.62))
			a.solid(8.0, 4.4, 5.6, Vector3(-0.3, 2.2, 0))
			# Yuvarlak tahıl silosu ikilisi (Büyükkaya)
			for x in [-1.9, 1.9]:
				b.cyl("stone", 1.75, 1.85, 0.9, Vector3(x, 0.45, 0))
				b.cyl("wall", 1.5, 1.7, 2.6, Vector3(x, 2.2, 0))
				b.ball("straw", 1.75, 2.0, Vector3(x, 3.4, 0), Vector3.ONE, true)
				b.box("wood", 0.7, 0.9, 0.2, Vector3(x, 2.0, -1.6))
			b.solid(7.4, 4.0, 3.6, Vector3(0, 2.0, 0))
		"seljuk_caravanserai":
			# Kesme taş konak, sivri kemerli taç kapı, turkuaz çini kuşak
			a.box("wall", 7.2, 3.6, 5.2, Vector3(0, 1.8, 0.2))
			a.box("wall", 2.8, 4.9, 0.9, Vector3(0, 2.45, -2.7))
			a.arch("dark", 1.4, 2.2, Vector3(0, 1.1, -3.14))
			a.box("accent", 2.4, 0.4, 0.08, Vector3(0, 4.3, -3.17))
			a.box("accent", 7.25, 0.22, 5.25, Vector3(0, 3.2, 0.2))
			for x in [-2.6, 2.6]:
				a.arch("dark", 0.6, 0.9, Vector3(x, 1.8, -2.41))
			a.box("stone", 7.5, 0.3, 5.5, Vector3(0, 3.7, 0.2))
			a.solid(7.4, 4.6, 6.2, Vector3(0, 2.3, -0.2))
			# Kümbet: çokgen gövde, konik külah
			b.box("stone", 4.8, 1.1, 4.8, Vector3(0, 0.55, 0))
			b.cyl("wall", 2.0, 2.1, 4.4, Vector3(0, 3.3, 0), Vector3.ZERO, 12)
			b.cyl("accent", 2.15, 2.15, 0.4, Vector3(0, 5.4, 0), Vector3.ZERO, 12)
			b.cyl("accent", 0.05, 2.3, 3.4, Vector3(0, 7.3, 0), Vector3.ZERO, 12)
			b.arch("dark", 0.9, 1.5, Vector3(0, 2.0, -2.06), 0.3)
			b.solid(4.8, 7.0, 4.8, Vector3(0, 3.5, 0))
			# Tek kubbeli küçük han
			c.box("wall", 6.0, 3.0, 6.0, Vector3(0, 1.5, 0))
			c.ball("stone", 2.5, 3.6, Vector3(0, 3.0, 0), Vector3.ONE, true)
			for x in [-1.8, 0.0, 1.8]:
				c.arch("dark", 1.1, 1.5, Vector3(x, 0.9, -3.02))
			c.solid(6.0, 4.0, 6.0, Vector3(0, 2.0, 0))
		"maya_pyramid":
			# Taş platform üstünde dal örgü duvarlı, sazdan dik çatılı ev (na)
			a.box("stone", 7.4, 0.7, 5.4, Vector3(0, 0.35, 0))
			a.box("stone", 2.4, 0.35, 1.0, Vector3(0, 0.17, -3.1))
			a.box("wall", 5.8, 2.0, 3.6, Vector3(0, 1.7, 0))
			for x in [-2.8, -1.4, 1.4, 2.8]:
				a.cyl("wood", 0.09, 0.09, 2.2, Vector3(x, 1.75, -1.86), Vector3.ZERO, 8)
			a.hip("straw", 7.4, 3.2, 5.4, Vector3(0, 4.2, 0))
			a.box("dark", 1.0, 1.7, 0.1, Vector3(0, 1.55, -1.84))
			a.solid(7.4, 4.0, 5.4, Vector3(0, 2.0, 0))
			# Küçük tapınak: kırmızı kutsal oda ve çatı tarağı
			for i in range(4):
				b.box("stone", 8.0 - 1.4 * float(i), 1.1, 8.0 - 1.4 * float(i), Vector3(0, 0.55 + 1.1 * float(i), 0))
			b.box("stone", 1.8, 0.5, 5.6, Vector3(0, 2.2, -2.8), Vector3(-39, 0, 0))
			b.box("accent", 3.0, 1.8, 2.4, Vector3(0, 5.3, 0.2))
			b.box("dark", 0.8, 1.4, 0.1, Vector3(0, 5.1, -1.02))
			b.box("stone", 3.3, 0.4, 2.7, Vector3(0, 6.4, 0.2))
			b.box("accent", 2.4, 2.2, 0.6, Vector3(0, 7.7, 0.6))
			b.solid(8.0, 5.0, 8.0, Vector3(0, 2.5, 0))
		"andalusian_noria":
			# Badanalı avlulu ev, at nalı kemer, kırmızı-beyaz kemer taşları, alçak kiremit
			a.box("wall", 7.2, 3.2, 3.4, Vector3(0, 1.6, 1.2))
			a.box("wall", 2.4, 5.0, 3.4, Vector3(-2.4, 2.5, 1.2))
			a.roof("roof", 5.4, 0.8, 4.0, Vector3(1.4, 3.6, 1.2))
			a.hip("roof", 3.0, 1.0, 4.0, Vector3(-2.4, 5.5, 1.2))
			a.box("wall", 7.2, 1.7, 0.3, Vector3(0, 0.85, -2.8))
			for i in range(7):
				var ang := PI * float(i) / 6.0
				a.box("accent" if i % 2 == 0 else "white", 0.42, 0.3, 0.42, Vector3(cos(ang) * 0.85, 1.75 + sin(ang) * 0.85, -2.82), Vector3(0, 0, rad_to_deg(ang)))
			a.arch("dark", 1.25, 1.6, Vector3(0, 0.95, -2.84), 0.4)
			for x in [0.8, 2.6]:
				a.arch("dark", 0.7, 0.9, Vector3(x, 1.9, -0.52))
			a.box("wood", 1.2, 0.9, 0.5, Vector3(-2.4, 3.9, -0.7))
			a.box("wall", 0.3, 1.7, 2.4, Vector3(-3.45, 0.85, -1.6))
			a.box("wall", 0.3, 1.7, 2.4, Vector3(3.45, 0.85, -1.6))
			a.solid(7.2, 4.2, 5.8, Vector3(0, 2.1, 0))
			# Kemerli çarşı evi
			b.box("wall", 7.4, 4.6, 4.6, Vector3(0, 2.3, 0))
			b.roof("roof", 8.0, 1.0, 5.4, Vector3(0, 5.1, 0))
			for x in [-2.5, 0.0, 2.5]:
				b.arch("accent", 1.9, 1.7, Vector3(x, 0.9, -2.3), 0.1)
				b.arch("dark", 1.5, 1.7, Vector3(x, 0.85, -2.34), 0.12)
				b.arch("accent", 0.7, 0.7, Vector3(x, 3.4, -2.32), 0.1)
			b.solid(7.4, 5.0, 4.6, Vector3(0, 2.5, 0))
		"ottoman_divan":
			# Taş zemin kat, payandalı cumba, sık pencereler, geniş saçaklı kırma çatı
			for k in [[a, "wall"], [b, "wall2"]]:
				var h: Kit = k[0]
				var w: String = k[1]
				h.box("stone", 6.2, 2.6, 4.8, Vector3(0, 1.3, 0.3))
				h.box(w, 7.0, 2.6, 5.8, Vector3(0, 3.9, 0))
				h.box(w, 2.8, 2.2, 1.0, Vector3(0, 4.0, -3.3))
				h.box("wood", 7.1, 0.2, 5.9, Vector3(0, 2.6, 0))
				h.box("wood", 7.1, 0.2, 5.9, Vector3(0, 5.2, 0))
				h.hip("roof", 9.0, 1.7, 8.0, Vector3(0, 6.1, -0.2))
				for x in [-1.1, 1.1]:
					h.box("wood", 0.16, 1.3, 0.16, Vector3(x, 2.2, -2.9), Vector3(48, 0, 0))
				for x in [-2.7, -1.8, 1.8, 2.7]:
					h.box("dark", 0.55, 1.2, 0.1, Vector3(x, 4.0, -2.93))
				for x in [-0.8, 0.0, 0.8]:
					h.box("dark", 0.55, 1.2, 0.1, Vector3(x, 4.1, -3.83))
				h.box("wood", 1.3, 2.1, 0.12, Vector3(0, 1.05, -2.14))
				h.box("wood", 0.12, 2.4, 0.12, Vector3(-3.45, 3.9, -2.9))
				h.box("wood", 0.12, 2.4, 0.12, Vector3(3.45, 3.9, -2.9))
				h.solid(6.4, 5.4, 5.2, Vector3(0, 2.7, 0.2))
			c.box("stone", 6.4, 3.2, 5.0, Vector3(0, 1.6, 0)) # kubbeli hamam
			for x in [-1.6, 1.6]:
				c.ball("accent", 1.5, 2.2, Vector3(x, 3.2, 0), Vector3.ONE, true)
			c.arch("dark", 1.1, 1.6, Vector3(0, 0.9, -2.52))
			c.solid(6.4, 4.0, 5.0, Vector3(0, 2.0, 0))
		"anatolian_farm":
			# Kerpiç köy evi: toprak düz dam, dışa çıkan mertekler, loğ taşı
			a.box("stone", 7.4, 0.5, 4.8, Vector3(0, 0.25, 0))
			a.box("wall", 7.2, 2.4, 4.6, Vector3(0, 1.7, 0))
			a.box("straw", 7.9, 0.4, 5.4, Vector3(0, 3.1, 0))
			for i in range(9):
				a.cyl("wood", 0.09, 0.09, 6.0, Vector3(-3.2 + 0.8 * float(i), 2.85, 0), Vector3(90, 0, 0), 8)
			a.cyl("stone", 0.25, 0.25, 1.2, Vector3(2.0, 3.55, 0.5), Vector3(0, 0, 90))
			a.box("accent", 1.0, 1.9, 0.1, Vector3(-0.6, 1.3, -2.32))
			for x in [-2.5, 1.6]:
				a.box("accent", 0.8, 0.8, 0.1, Vector3(x, 1.9, -2.32))
			a.box("wall", 0.6, 1.1, 0.6, Vector3(-2.8, 3.8, 0.8))
			a.solid(7.4, 3.6, 4.9, Vector3(0, 1.8, 0))
			# Samanlık ve ot yığınları
			b.box("wood", 5.0, 2.4, 4.0, Vector3(-0.8, 1.2, 0.4))
			b.roof("straw", 5.8, 1.6, 4.8, Vector3(-0.8, 3.2, 0.4))
			b.box("dark", 2.0, 1.9, 0.1, Vector3(-0.8, 0.95, -1.62))
			b.ball("straw", 1.3, 2.8, Vector3(3.0, 0.9, 0.6))
			b.ball("straw", 0.9, 1.9, Vector3(2.8, 0.6, -1.5))
			b.solid(5.0, 3.0, 4.0, Vector3(-0.8, 1.5, 0.4))
			b.solid(2.2, 2.0, 3.4, Vector3(3.0, 1.0, -0.2))
		"rail_station_1877":
			# Tuğla lojman: kemerli pencereler, taş köşeler, Marsilya kiremitli kırma çatı
			a.box("stone", 7.0, 0.6, 5.0, Vector3(0, 0.3, 0))
			a.box("wall", 6.8, 5.0, 4.8, Vector3(0, 3.1, 0))
			a.box("white", 7.0, 0.2, 5.0, Vector3(0, 3.1, 0))
			a.hip("roof", 8.0, 1.8, 6.0, Vector3(0, 6.5, 0))
			for x in [-3.35, 3.35]:
				a.box("white", 0.35, 5.0, 0.35, Vector3(x, 3.1, -2.35))
			for y in [1.7, 4.2]:
				for x in [-2.2, 0.0, 2.2]:
					if y < 2.0 and x == 0.0:
						continue
					a.arch("white", 0.95, 1.2, Vector3(x, y, -2.41), 0.08)
					a.arch("glass", 0.7, 1.1, Vector3(x, y, -2.44), 0.1)
			a.arch("accent", 1.2, 1.9, Vector3(0, 1.4, -2.42))
			a.box("wall", 0.7, 2.0, 0.7, Vector3(2.2, 7.0, 0.8))
			a.solid(7.0, 5.8, 5.0, Vector3(0, 2.9, 0))
			# Su kulesi: tuğla kaide, perçinli çelik depo
			b.cyl("wall", 1.7, 2.0, 4.6, Vector3(0, 2.3, 0), Vector3.ZERO, 12)
			b.cyl("metal", 2.4, 2.4, 2.6, Vector3(0, 5.9, 0))
			b.cyl("accent", 0.1, 2.6, 0.9, Vector3(0, 7.6, 0))
			b.box("metal", 0.3, 0.3, 2.4, Vector3(0, 4.4, -2.6))
			b.solid(4.0, 6.0, 4.0, Vector3(0, 3.0, 0))
			# Zahire deposu
			c.box("wall", 8.0, 3.4, 5.0, Vector3(0, 1.7, 0))
			c.roof("metal", 8.6, 1.5, 5.8, Vector3(0, 4.1, 0))
			for x in [-2.3, 2.3]:
				c.box("accent", 2.0, 2.4, 0.12, Vector3(x, 1.2, -2.52))
			c.solid(8.0, 4.0, 5.0, Vector3(0, 2.0, 0))
		"modern_dam":
			# Orta katlı apartman: balkonlar, çatıda güneş paneli
			a.box("wall", 7.4, 9.6, 5.6, Vector3(0, 4.8, 0))
			for f in range(3):
				var y := 1.9 + 3.1 * float(f)
				a.box("glass", 6.6, 1.5, 0.1, Vector3(0, y, -2.82))
				a.box("glass", 6.6, 1.5, 0.1, Vector3(0, y, 2.82))
				if f > 0:
					a.box("white", 3.0, 0.15, 1.1, Vector3(1.8, y - 1.0, -3.3))
					a.box("accent", 3.0, 0.8, 0.08, Vector3(1.8, y - 0.55, -3.82))
			for x in [-2.0, 0.6]:
				a.box("solar", 2.2, 0.1, 2.6, Vector3(x, 10.1, 0), Vector3(-22, 0, 0))
			a.solid(7.4, 9.6, 5.8, Vector3(0, 4.8, 0))
			# Gökdelen
			b.box("glass", 6.6, 24.0, 6.6, Vector3(0, 12.0, 0))
			for f in range(12):
				b.box("white", 6.8, 0.35, 6.8, Vector3(0, 0.2 + 2.0 * float(f), 0))
			for x in [-3.35, 3.35]:
				for z in [-3.35, 3.35]:
					b.box("wall", 0.4, 24.6, 0.4, Vector3(x, 12.3, z))
			b.cyl("metal", 0.05, 0.12, 5.0, Vector3(0, 26.5, 0))
			b.solid(6.9, 24.0, 6.9, Vector3(0, 12.0, 0))
			# Yeşil çatılı iş merkezi
			c.box("wall", 8.4, 5.6, 6.4, Vector3(0, 2.8, 0))
			c.box("glass", 8.0, 4.2, 0.1, Vector3(0, 2.6, -3.22))
			c.box("leaf", 8.0, 0.4, 6.0, Vector3(0, 5.8, 0))
			for x in [-2.6, 0.0, 2.6]:
				c.ball("leaf2", 0.8, 1.4, Vector3(x, 6.4, 0.6))
			c.box("accent", 2.8, 0.15, 1.6, Vector3(0, 2.6, -3.9))
			c.solid(8.4, 6.0, 6.5, Vector3(0, 3.0, 0))
		"regenerative_biofarm":
			# Sırtı toprağa gömülü, çatısı yeşil, önü camlı ev
			a.box("wall", 7.2, 2.8, 4.0, Vector3(0, 1.4, 0.4))
			a.box("clear", 7.0, 2.6, 1.5, Vector3(0, 1.3, -2.3))
			for i in range(5):
				a.box("wood", 0.14, 2.7, 0.14, Vector3(-3.4 + 1.7 * float(i), 1.35, -3.05))
			a.box("leaf", 7.8, 0.5, 5.0, Vector3(0, 3.0, 0.4), Vector3(4, 0, 0))
			a.ball("leaf", 4.4, 5.4, Vector3(0, 0.2, 2.6), Vector3(1.0, 1.0, 0.55))
			for x in [-2.4, 2.4]:
				a.box("solar", 2.0, 0.08, 1.3, Vector3(x, 3.6, -0.6), Vector3(-28, 0, 0))
			a.box("wood", 1.0, 2.0, 0.1, Vector3(0, 1.0, -1.63))
			a.solid(7.8, 3.6, 7.0, Vector3(0, 1.8, 0.6))
			# Tünel sera
			b.cyl("clear", 2.4, 2.4, 8.0, Vector3(0, 0.2, 0), Vector3(0, 0, 90), 20)
			for i in range(5):
				b.cyl("white", 2.46, 2.46, 0.12, Vector3(-4.0 + 2.0 * float(i), 0.2, 0), Vector3(0, 0, 90), 20)
			for z in [-1.2, 0.0, 1.2]:
				b.box("leaf", 7.4, 0.8, 0.6, Vector3(0, 0.5, z))
			b.solid(8.0, 2.6, 4.8, Vector3(0, 1.3, 0))
			# Rüzgâr türbini ve ahşap kooperatif evi
			c.box("wood", 5.4, 3.0, 4.4, Vector3(-0.6, 1.5, 0))
			c.roof("leaf", 6.2, 1.3, 5.2, Vector3(-0.6, 3.6, 0))
			c.box("glass", 2.6, 1.6, 0.1, Vector3(-0.6, 1.6, -2.22))
			c.cyl("white", 0.12, 0.26, 11.0, Vector3(3.4, 5.5, 0.6))
			for i in range(3):
				var t := TAU * float(i) / 3.0
				c.box("white", 0.28, 3.6, 0.08, Vector3(3.4 + sin(t) * 1.8, 11.0 + cos(t) * 1.8, 0.25), Vector3(0, 0, -rad_to_deg(t)))
			c.solid(5.4, 3.6, 4.4, Vector3(-0.6, 1.8, 0))
			c.solid(0.6, 11.0, 0.6, Vector3(3.4, 5.5, 0.6))
		_:
			# Yuvarlak köşeli beyaz kıyı araştırma binası, mavi cam şerit
			a.box("wall", 5.4, 4.6, 5.0, Vector3(0, 2.3, 0))
			for x in [-2.7, 2.7]:
				a.cyl("wall", 2.5, 2.5, 4.6, Vector3(x, 2.3, 0), Vector3.ZERO, 24)
				for y in [1.6, 3.5]:
					a.cyl("glass", 2.55, 2.55, 0.8, Vector3(x, y, 0), Vector3.ZERO, 24)
			for y in [1.6, 3.5]:
				a.box("glass", 5.4, 0.8, 5.1, Vector3(0, y, 0))
			a.box("solar", 5.0, 0.1, 3.4, Vector3(0, 5.2, 0), Vector3(-16, 0, 0))
			a.box("accent", 1.6, 2.2, 0.14, Vector3(0, 1.1, -2.6))
			a.solid(9.6, 4.8, 5.0, Vector3(0, 2.4, 0))
			# Temiz su depoları ve boru köprüsü
			for x in [-2.1, 2.1]:
				b.cyl("wall", 1.8, 1.8, 4.4, Vector3(x, 2.2, 0), Vector3.ZERO, 24)
				b.cyl("accent", 1.84, 1.84, 0.5, Vector3(x, 3.4, 0), Vector3.ZERO, 24)
				b.ball("wall", 1.8, 1.2, Vector3(x, 4.4, 0), Vector3.ONE, true)
			b.cyl("metal", 0.18, 0.18, 7.6, Vector3(0, 0.7, -2.2), Vector3(0, 0, 90))
			b.solid(7.8, 4.6, 4.4, Vector3(0, 2.3, -0.2))
			# Güneş tarlası
			for z in [-1.8, 1.8]:
				c.box("solar", 7.6, 0.1, 2.4, Vector3(0, 1.4, z), Vector3(-30, 0, 0))
				for x in [-3.0, 0.0, 3.0]:
					c.box("metal", 0.14, 1.5, 0.14, Vector3(x, 0.7, z))
			c.solid(7.6, 1.8, 6.0, Vector3(0, 0.9, 0))
	var out: Array = [a, b]
	if not c.tools.is_empty():
		out.append(c)
	return out


# =============================================================================
# TOPLUMSAL MEYDAN ANITI (ön cephe -X, taban en çok 7 x 13)
# =============================================================================
static func _monument(theme: String) -> Kit:
	var k := Kit.new()
	k.solid(6.4, 6.8, 13.2, Vector3(0.1, 3.4, 0))
	match theme:
		"ionian_coast": # Alınlıklı, sütunlu İyon tapınağı
			for i in range(3):
				k.box("stone", 7.0 - 0.5 * float(i), 0.4, 13.4 - 0.5 * float(i), Vector3(0, 0.2 + 0.4 * float(i), 0))
			k.box("wall", 3.4, 4.6, 9.6, Vector3(0.4, 3.5, 0))
			for i in range(6):
				for x in [-2.6, 2.6]:
					k.cyl("white", 0.32, 0.40, 4.4, Vector3(x, 3.4, -5.6 + 2.24 * float(i)))
					k.box("white", 0.95, 0.25, 0.95, Vector3(x, 5.7, -5.6 + 2.24 * float(i)))
			k.box("white", 6.4, 0.6, 12.6, Vector3(0, 6.1, 0))
			k.roof("roof", 6.8, 1.7, 13.0, Vector3(0, 7.25, 0))
			k.box("accent", 0.1, 2.8, 1.6, Vector3(-1.35, 2.6, 0))
		"urartian_quarry": # Kare planlı kule tapınak (susi), bronz kalkanlar
			k.box("stone", 7.0, 1.6, 13.0, Vector3(0, 0.8, 0))
			k.box("stone", 6.0, 3.0, 6.4, Vector3(0, 3.1, 0))
			k.box("wall", 5.6, 5.6, 6.0, Vector3(0, 7.4, 0))
			k.crenels("wall", 6.2, 6.6, 10.2, 0.6)
			for z in [-2.7, 2.7]:
				k.box("stone", 0.5, 8.8, 0.9, Vector3(-3.0, 6.0, z))
			k.box("dark", 0.3, 3.0, 1.6, Vector3(-3.05, 3.1, 0))
			for z in [-1.7, 1.7]:
				k.cyl("accent", 0.65, 0.65, 0.16, Vector3(-3.1, 5.6, z), Vector3(0, 0, 90))
			for z in [-5.0, 5.0]:
				k.cyl("accent", 0.9, 0.5, 1.2, Vector3(-1.6, 2.2, z)) # bronz kazanlar
		"hittite_palace": # Düz damlı tapınak ve aslanlı kapı
			k.box("stone", 7.0, 1.4, 13.2, Vector3(0, 0.7, 0))
			k.box("wall", 5.8, 4.4, 12.0, Vector3(0.4, 3.6, 0))
			k.box("wall2", 6.4, 0.5, 12.8, Vector3(0.4, 6.0, 0))
			k.crenels("wall2", 6.4, 12.8, 6.2, 0.6)
			for z in [-1.7, 1.7]:
				k.box("stone", 1.5, 4.8, 1.1, Vector3(-3.0, 2.4, z))
				k.box("stone", 1.5, 1.3, 0.8, Vector3(-3.9, 1.5, z)) # aslan gövdesi
				k.ball("stone", 0.6, 1.2, Vector3(-4.6, 2.4, z))
			k.box("stone", 1.6, 0.9, 4.6, Vector3(-3.0, 5.2, 0))
			k.box("dark", 0.2, 3.4, 2.2, Vector3(-2.6, 2.8, 0))
			for z in [-4.6, 4.6]:
				k.box("accent", 0.1, 1.2, 1.2, Vector3(-2.55, 4.0, z))
		"seljuk_caravanserai": # Medrese: taç kapı, turkuaz kubbe, konik külah
			k.box("wall", 6.4, 4.6, 13.0, Vector3(0.2, 2.3, 0))
			k.box("wall", 1.2, 7.0, 4.2, Vector3(-3.0, 3.5, 0))
			k.cyl("dark", 1.2, 1.2, 0.3, Vector3(-3.6, 3.2, 0), Vector3(0, 0, 90))
			k.box("dark", 0.3, 3.2, 2.4, Vector3(-3.6, 1.6, 0))
			k.box("accent", 0.1, 0.6, 3.8, Vector3(-3.65, 5.4, 0))
			k.ball("accent", 2.6, 4.0, Vector3(0.6, 4.6, 0), Vector3.ONE, true)
			k.cyl("wall", 1.4, 1.4, 1.6, Vector3(0.6, 5.2, 4.6), Vector3.ZERO, 12)
			k.cyl("accent", 0.05, 1.6, 2.6, Vector3(0.6, 7.3, 4.6), Vector3.ZERO, 12)
		"maya_pyramid": # Dik basamaklı tapınak, merdiven, kırmızı oda, çatı tarağı
			for i in range(8):
				var s := 1.0 - 0.09 * float(i)
				k.box("stone", 7.2 * s + 1.2, 1.3, 13.2 * s, Vector3(0.6, 0.65 + 1.3 * float(i), 0))
			for i in range(20):
				k.box("stone", 0.9, 0.52, 3.0, Vector3(-3.9 + 0.13 * float(i), 0.26 + 0.52 * float(i), 0))
			k.box("accent", 3.4, 2.4, 4.6, Vector3(0.6, 11.5, 0))
			k.box("dark", 0.1, 1.8, 1.2, Vector3(-1.12, 11.3, 0))
			k.box("stone", 3.8, 0.5, 5.0, Vector3(0.6, 12.9, 0))
			k.box("accent", 0.9, 3.6, 3.8, Vector3(1.2, 14.9, 0))
			for z in [-1.0, 1.0]:
				k.box("dark", 1.0, 0.9, 0.7, Vector3(1.2, 15.0, z))
		"andalusian_noria": # Çift renkli kemer dizisi ve kare kule
			k.box("wall", 6.0, 4.6, 13.0, Vector3(0.4, 2.3, 0))
			k.roof("roof", 6.8, 1.2, 13.6, Vector3(0.4, 5.2, 0))
			for i in range(5):
				var z := -5.2 + 2.6 * float(i)
				k.box("dark", 0.2, 2.2, 1.7, Vector3(-2.65, 1.3, z))
				k.cyl("dark", 0.95, 0.95, 0.2, Vector3(-2.65, 2.5, z), Vector3(0, 0, 90), 18)
				for j in range(7):
					var t := PI * float(j) / 6.0
					k.box("accent" if j % 2 == 0 else "white", 0.24, 0.42, 0.34, Vector3(-2.68, 2.5 + sin(t) * 1.15, z + cos(t) * 1.15), Vector3(-rad_to_deg(t), 0, 0))
			k.box("wall2", 3.0, 11.0, 3.0, Vector3(1.2, 5.5, 4.6))
			k.box("stone", 3.4, 0.4, 3.4, Vector3(1.2, 9.0, 4.6))
			k.hip("roof", 3.6, 1.4, 3.6, Vector3(1.2, 11.7, 4.6))
			k.box("dark", 0.1, 1.4, 0.8, Vector3(-0.32, 10.0, 4.6))
		"ottoman_divan": # Merkezî kubbeli külliye, yarım kubbeler, revak
			k.box("stone", 6.2, 4.4, 9.0, Vector3(0.5, 2.2, 0))
			k.cyl("stone", 2.9, 3.0, 1.2, Vector3(0.5, 5.0, 0), Vector3.ZERO, 16)
			k.ball("accent", 2.9, 4.4, Vector3(0.5, 5.5, 0), Vector3.ONE, true)
			for z in [-3.6, 3.6]:
				k.ball("accent", 1.7, 2.4, Vector3(0.5, 4.3, z), Vector3.ONE, true)
			k.cyl("glow", 0.06, 0.12, 0.9, Vector3(0.5, 8.0, 0))
			for i in range(5):
				var z := -5.2 + 2.6 * float(i)
				k.cyl("white", 0.16, 0.19, 2.6, Vector3(-3.0, 1.3, z))
				if i < 4:
					k.ball("accent", 1.05, 1.5, Vector3(-2.5, 2.8, z + 1.3), Vector3.ONE, true)
			k.box("stone", 1.6, 0.3, 11.2, Vector3(-2.6, 2.7, 0))
			for z in [-2.6, 0.0, 2.6]:
				k.box("dark", 0.1, 1.6, 0.9, Vector3(-2.65, 1.3, z))
		"anatolian_farm": # Köy odası ve taş kule değirmen
			k.box("stone", 6.2, 1.0, 13.0, Vector3(0, 0.5, 0))
			k.box("wall", 5.6, 2.8, 7.6, Vector3(0.2, 2.4, -2.4))
			k.box("straw", 6.4, 0.45, 8.6, Vector3(0.2, 4.0, -2.4))
			for i in range(5):
				k.cyl("wood", 0.12, 0.12, 2.8, Vector3(-3.0, 2.4, -5.8 + 1.7 * float(i)), Vector3.ZERO, 8)
			k.box("accent", 0.1, 1.9, 1.0, Vector3(-2.63, 1.95, -2.4))
			k.cyl("stone", 1.9, 2.4, 5.6, Vector3(0.4, 3.8, 4.2))
			k.cyl("straw", 0.1, 2.3, 1.8, Vector3(0.4, 7.5, 4.2))
			for t in [20.0, 110.0]:
				k.box("wood", 0.1, 7.4, 0.5, Vector3(-2.1, 6.2, 4.2), Vector3(t, 0, 0))
		"rail_station_1877": # Saat kuleli telgrafhane
			k.box("stone", 6.4, 0.7, 13.0, Vector3(0, 0.35, 0))
			k.box("wall", 5.8, 4.6, 12.4, Vector3(0.2, 3.0, 0))
			k.hip("roof", 7.0, 1.8, 13.8, Vector3(0.2, 6.2, 0))
			k.box("wall", 2.6, 9.6, 2.6, Vector3(-1.6, 4.8, 0))
			k.hip("metal", 3.2, 2.0, 3.2, Vector3(-1.6, 10.6, 0))
			k.cyl("white", 0.9, 0.9, 0.12, Vector3(-2.95, 8.2, 0), Vector3(0, 0, 90), 20)
			k.box("dark", 0.14, 0.7, 0.08, Vector3(-3.02, 8.5, 0))
			k.box("dark", 0.14, 0.08, 0.5, Vector3(-3.02, 8.2, 0.2))
			for z in [-5.0, -3.3, 3.3, 5.0]:
				k.box("white", 0.1, 2.0, 1.1, Vector3(-2.72, 3.0, z))
				k.box("glass", 0.14, 1.8, 0.9, Vector3(-2.74, 3.0, z))
			k.box("accent", 0.12, 2.2, 1.4, Vector3(-2.95, 1.8, 0))
			for z in [-5.6, 5.6]:
				k.cyl("wood", 0.08, 0.1, 9.0, Vector3(1.0, 6.5, z), Vector3.ZERO, 8)
		"modern_dam": # Cam konsey binası, güneş saçağı, dijital baraj göstergesi
			k.box("wall", 6.4, 0.5, 13.2, Vector3(0, 0.25, 0))
			k.box("glass", 5.4, 6.0, 12.0, Vector3(0.4, 3.5, 0))
			for y in [2.4, 4.4, 6.5]:
				k.box("white", 5.7, 0.25, 12.3, Vector3(0.4, y, 0))
			k.box("solar", 7.6, 0.12, 13.4, Vector3(0, 7.4, 0), Vector3(0, 0, 8))
			k.box("dark", 0.2, 2.4, 4.6, Vector3(-2.6, 4.4, -2.6))
			for i in range(5):
				k.box("water" if i < 2 else "accent", 0.1, 0.3 + 0.35 * float(i), 0.5, Vector3(-2.74, 3.6 + 0.17 * float(i), -4.2 + 0.8 * float(i)))
		"regenerative_biofarm": # Tohum kütüphanesi: cam kubbe ve ahşap iskelet
			k.box("wood", 6.4, 0.5, 13.0, Vector3(0, 0.25, 0))
			k.ball("clear", 3.2, 5.6, Vector3(0.2, 0.5, -3.0), Vector3(1, 1, 1.05), true)
			k.ball("leaf", 1.4, 2.8, Vector3(0.2, 1.8, -3.0))
			k.cyl("bark", 0.14, 0.2, 1.6, Vector3(0.2, 1.2, -3.0))
			for i in range(6):
				var t := TAU * float(i) / 6.0
				k.box("white", 0.12, 5.6, 0.12, Vector3(0.2 + cos(t) * 2.2, 3.2, -3.0 + sin(t) * 2.2), Vector3(-rad_to_deg(sin(t)) * 0.55, 0, rad_to_deg(cos(t)) * 0.55))
			k.box("wall", 5.4, 3.4, 5.6, Vector3(0.4, 2.2, 3.4))
			k.box("leaf", 6.0, 0.5, 6.2, Vector3(0.4, 4.1, 3.4))
			k.box("clear", 0.1, 2.4, 4.6, Vector3(-2.36, 2.0, 3.4))
		_: # Kıyı su bilim merkezi
			k.box("wall", 6.4, 0.6, 13.2, Vector3(0, 0.3, 0))
			k.cyl("wall", 3.0, 3.0, 6.4, Vector3(0.2, 3.5, -3.2), Vector3.ZERO, 28)
			for y in [2.2, 4.0, 5.8]:
				k.cyl("glass", 3.06, 3.06, 0.9, Vector3(0.2, y, -3.2), Vector3.ZERO, 28)
			k.box("wall", 5.0, 4.0, 6.0, Vector3(0.4, 2.6, 3.4))
			k.box("glass", 0.1, 2.6, 5.2, Vector3(-2.14, 2.6, 3.4))
			k.box("solar", 6.0, 0.12, 6.6, Vector3(0.2, 5.4, 3.4), Vector3(0, 0, 14))
			k.cyl("water", 0.5, 0.5, 5.0, Vector3(-2.8, 3.0, 0.2))
	return k


# =============================================================================
# İŞ SAHASI (yalnız ortak bina kullanan şehirler için; x -14..-6)
# =============================================================================
static func _work_kit(theme: String) -> Kit:
	var k := Kit.new()
	match theme:
		"seljuk_caravanserai": # Sıralı kehriz bacaları ve çıkrıklar
			for i in range(5):
				var z := -9.6 + 4.8 * float(i)
				k.cyl("wall2", 0.9, 2.3, 1.1, Vector3(-9.0, 0.55, z))
				k.cyl("dark", 0.75, 0.75, 0.06, Vector3(-9.0, 1.12, z))
				for s in [-0.9, 0.9]:
					k.box("wood", 0.14, 1.7, 0.14, Vector3(-9.0 + s, 1.9, z))
				k.cyl("wood", 0.16, 0.16, 2.1, Vector3(-9.0, 2.6, z), Vector3(0, 0, 90))
				k.cyl("straw", 0.03, 0.03, 1.4, Vector3(-9.0, 1.9, z), Vector3.ZERO, 6)
				k.solid(3.6, 1.6, 3.6, Vector3(-9.0, 0.8, z))
		"maya_pyramid": # Basamaklı teraslar ve kapaklı chultun sarnıçları
			for i in range(4):
				k.box("stone", 7.6 - 1.5 * float(i), 0.9, 19.0 - 2.4 * float(i), Vector3(-11.0 - 0.7 * float(i), 0.45 + 0.9 * float(i), 0))
				for j in range(6 - i):
					k.cyl("leaf", 0.05, 0.3, 1.0, Vector3(-7.7 - 1.45 * float(i), 1.4 + 0.9 * float(i), -7.0 + 2.8 * float(j)), Vector3.ZERO, 6)
			k.solid(7.6, 3.6, 19.0, Vector3(-11.0, 1.8, 0))
			for z in [-6.0, 0.0, 6.0]:
				k.cyl("white", 0.9, 1.2, 0.5, Vector3(-5.2, 0.25, z))
				k.cyl("dark", 0.5, 0.5, 0.06, Vector3(-5.2, 0.52, z))
		"ottoman_divan": # Kubbeli kapan (tahıl ambarı) ve çuvallar
			k.box("stone", 6.4, 4.0, 18.0, Vector3(-10.5, 2.0, 0))
			for i in range(5):
				var z := -7.2 + 3.6 * float(i)
				k.ball("accent", 1.6, 2.2, Vector3(-10.5, 4.0, z), Vector3.ONE, true)
				k.box("dark", 0.2, 2.0, 1.6, Vector3(-7.32, 1.0, z))
				k.cyl("dark", 0.8, 0.8, 0.2, Vector3(-7.32, 2.0, z), Vector3(0, 0, 90))
				k.ball("straw", 0.5, 0.9, Vector3(-6.6, 0.4, z + 1.2))
			k.solid(6.6, 5.0, 18.0, Vector3(-10.5, 2.5, 0))
		"anatolian_farm": # Harman yeri, saman yığınları, ambar
			k.cyl("straw", 4.0, 4.1, 0.12, Vector3(-9.0, 0.06, 0), Vector3.ZERO, 24)
			for p in [Vector3(-11.5, 0, -7.5), Vector3(-8.0, 0, -8.5), Vector3(-12.0, 0, 7.0)]:
				k.ball("straw", 1.8, 4.4, p + Vector3(0, 1.0, 0))
				k.solid(3.0, 3.0, 3.0, p + Vector3(0, 1.5, 0))
			k.box("wood", 4.6, 3.0, 5.4, Vector3(-9.4, 2.0, 8.6 + 1.4))
			k.roof("straw", 5.6, 1.5, 6.2, Vector3(-9.4, 4.2, 10.0))
			k.solid(4.8, 4.0, 5.6, Vector3(-9.4, 2.0, 10.0))
			k.box("wood", 2.2, 0.16, 1.2, Vector3(-9.0, 0.24, 0.6), Vector3(0, 24, 0)) # düven
		"regenerative_biofarm": # Yan yana seralar ve yağmur göleti
			for z in [-7.0, 0.0, 7.0]:
				k.cyl("clear", 2.5, 2.5, 8.0, Vector3(-10.5, 0.2, z), Vector3(0, 0, 90), 20)
				for i in range(5):
					k.cyl("white", 2.56, 2.56, 0.12, Vector3(-14.5 + 2.0 * float(i), 0.2, z), Vector3(0, 0, 90), 20)
				for r in [-1.3, 0.0, 1.3]:
					k.box("leaf", 7.4, 0.8, 0.6, Vector3(-10.5, 0.5, z + r))
				k.solid(8.0, 2.7, 5.0, Vector3(-10.5, 1.35, z))
		"coastal_desalination": # Ters osmoz tüpleri, depolar, beton rıhtım, su alma borusu
			k.box("wall", 7.0, 0.5, 26.0, Vector3(-9.5, 0.25, 0))
			for r in range(3):
				for i in range(6):
					k.cyl("white" if i % 2 == 0 else "accent", 0.28, 0.28, 5.4, Vector3(-9.8, 1.0 + 0.7 * float(r), -3.4 + 0.75 * float(i)), Vector3(0, 0, 90))
			k.solid(5.6, 2.8, 5.0, Vector3(-9.8, 1.4, -1.5))
			for z in [-9.0, 7.5]:
				k.cyl("wall", 2.4, 2.4, 5.0, Vector3(-9.8, 3.0, z), Vector3.ZERO, 24)
				k.cyl("accent", 2.45, 2.45, 0.5, Vector3(-9.8, 4.6, z), Vector3.ZERO, 24)
				k.solid(4.8, 5.5, 4.8, Vector3(-9.8, 2.7, z))
			for z in [-0.9, 0.0]:
				k.cyl("metal", 0.35, 0.35, 16.0, Vector3(-20.0, 0.6, z - 0.4), Vector3(0, 0, 90))
	return k


# =============================================================================
# AĞAÇLAR VE SOKAK EŞYALARI
# =============================================================================
static func _plant_kit(kind: String) -> Kit:
	var k := Kit.new()
	var r := 0.35
	match kind:
		"cypress":
			k.cyl("bark", 0.11, 0.16, 1.2, Vector3(0, 0.6, 0), Vector3.ZERO, 8)
			k.ball("leaf2", 0.62, 4.4, Vector3(0, 2.9, 0))
		"poplar":
			k.cyl("bark", 0.10, 0.18, 2.0, Vector3(0, 1.0, 0), Vector3.ZERO, 8)
			k.ball("leaf", 0.95, 6.4, Vector3(0, 4.6, 0))
		"palm":
			for i in range(5):
				k.cyl("bark", 0.17, 0.21, 1.2, Vector3(0.05 * float(i * i) * 0.3, 0.6 + 1.1 * float(i), 0), Vector3(0, 0, -2.0 * float(i)), 8)
			for i in range(9):
				var t := TAU * float(i) / 9.0
				k.box("leaf", 2.4, 0.06, 0.5, Vector3(0.24 + cos(t) * 1.05, 5.45, -sin(t) * 1.05), Vector3(0, rad_to_deg(t), -24.0))
			k.ball("wood", 0.3, 0.5, Vector3(0.24, 5.2, 0))
		"jungle":
			k.cyl("bark", 0.30, 0.55, 6.4, Vector3(0, 3.2, 0), Vector3.ZERO, 10)
			for i in range(4):
				var t := TAU * float(i) / 4.0
				k.box("bark", 1.3, 1.1, 0.14, Vector3(cos(t) * 0.6, 0.5, -sin(t) * 0.6), Vector3(0, rad_to_deg(t), 0))
				k.ball("leaf", 1.7, 1.7, Vector3(cos(t) * 1.5, 6.6 + 0.4 * float(i % 2), sin(t) * 1.5))
			k.ball("leaf2", 2.1, 2.0, Vector3(0, 7.5, 0))
			r = 0.7
		"orange":
			k.cyl("bark", 0.12, 0.17, 1.5, Vector3(0, 0.75, 0), Vector3.ZERO, 8)
			k.ball("leaf2", 1.15, 2.1, Vector3(0, 2.4, 0))
			for i in range(9):
				var t := 2.4 * float(i)
				k.ball("fruit", 0.13, 0.26, Vector3(cos(t) * 1.02, 1.95 + 0.11 * float(i), sin(t) * 1.02))
		"oak":
			k.cyl("bark", 0.26, 0.42, 2.4, Vector3(0, 1.2, 0), Vector3.ZERO, 10)
			for p in [Vector3(0, 4.1, 0), Vector3(-1.2, 3.4, 0.5), Vector3(1.2, 3.5, -0.4), Vector3(0.2, 3.3, 1.2), Vector3(-0.2, 3.4, -1.2)]:
				k.ball("leaf", 1.4, 2.0, p)
			r = 0.5
		"olive":
			k.cyl("bark", 0.24, 0.36, 1.6, Vector3(0, 0.8, 0), Vector3(0, 0, 7), 8)
			for p in [Vector3(0, 2.6, 0), Vector3(-0.8, 2.2, 0.4), Vector3(0.9, 2.3, -0.3)]:
				k.ball("leaf2", 1.05, 1.4, p)
		"street":
			k.box("dark", 1.3, 0.06, 1.3, Vector3(0, 0.05, 0))
			k.cyl("bark", 0.09, 0.12, 2.2, Vector3(0, 1.1, 0), Vector3.ZERO, 8)
			k.ball("leaf", 1.25, 2.4, Vector3(0, 3.2, 0))
		"stele":
			k.box("stone", 1.1, 0.4, 0.8, Vector3(0, 0.2, 0))
			k.box("stone", 0.8, 2.6, 0.36, Vector3(0, 1.6, 0))
			k.box("accent", 0.5, 0.5, 0.4, Vector3(0, 2.2, 0))
		"torch":
			k.cyl("wood", 0.07, 0.10, 2.4, Vector3(0, 1.2, 0), Vector3.ZERO, 8)
			k.cyl("dark", 0.30, 0.14, 0.4, Vector3(0, 2.5, 0))
			k.ball("glow", 0.2, 0.6, Vector3(0, 2.9, 0))
		"fence":
			for x in [-1.6, 0.0, 1.6]:
				k.box("wood", 0.14, 1.1, 0.14, Vector3(0, 0.55, x))
			for y in [0.45, 0.85]:
				k.box("wood", 0.08, 0.12, 3.6, Vector3(0, y, 0))
		"telegraph":
			k.cyl("wood", 0.09, 0.13, 7.0, Vector3(0, 3.5, 0), Vector3.ZERO, 8)
			for y in [5.9, 6.5]:
				k.box("wood", 1.5, 0.12, 0.12, Vector3(0, y, 0))
				for x in [-0.6, 0.6]:
					k.cyl("white", 0.06, 0.06, 0.16, Vector3(x, y + 0.13, 0), Vector3.ZERO, 6)
			r = 0.2
		"led":
			k.cyl("metal", 0.07, 0.11, 6.4, Vector3(0, 3.2, 0), Vector3.ZERO, 8)
			k.box("metal", 1.8, 0.1, 0.16, Vector3(0, 6.4, 0))
			for x in [-0.8, 0.8]:
				k.box("glow", 0.5, 0.06, 0.24, Vector3(x, 6.33, 0))
			r = 0.2
		"solar_lamp":
			k.cyl("wood", 0.08, 0.10, 3.4, Vector3(0, 1.7, 0), Vector3.ZERO, 8)
			k.box("solar", 0.9, 0.06, 0.6, Vector3(0, 3.6, 0), Vector3(-25, 0, 0))
			k.ball("glow", 0.16, 0.32, Vector3(0, 3.2, 0))
			r = 0.2
	k.solids.append([Vector3(r * 2.0, 2.4, r * 2.0 if kind != "fence" else 3.6), Vector3(0, 1.2, 0)])
	return k


## Bulvar kenarı dönem eşyaları
static func _prop_kits(theme: String) -> Array:
	var a := Kit.new()
	var b := Kit.new()
	match theme:
		"ionian_coast":
			for i in range(4): # amfora rafı
				a.ball("roof", 0.28, 0.9, Vector3(-0.9 + 0.6 * float(i), 0.55, 0))
				a.cyl("roof", 0.10, 0.10, 0.3, Vector3(-0.9 + 0.6 * float(i), 1.05, 0), Vector3.ZERO, 8)
			a.box("wood", 2.8, 0.2, 0.8, Vector3(0, 0.1, 0))
			a.solid(2.8, 1.2, 0.9, Vector3(0, 0.6, 0))
			for i in range(3): # devrik sütun tamburları
				b.cyl("white", 0.5, 0.5, 0.8, Vector3(0, 0.4 + 0.8 * float(i), 0))
			b.solid(1.1, 2.4, 1.1, Vector3(0, 1.2, 0))
		"urartian_quarry":
			for i in range(3):
				a.box("stone", 1.2, 0.7, 0.8, Vector3(-0.7 + 0.7 * float(i % 2) * 2.0, 0.35 + 0.7 * float(i / 2), 0))
			a.solid(2.6, 1.4, 1.0, Vector3(0, 0.7, 0))
			b.cyl("accent", 0.8, 0.4, 0.9, Vector3(0, 1.0, 0)) # üçayaklı bronz kazan
			for i in range(3):
				b.cyl("accent", 0.05, 0.05, 1.0, Vector3(cos(TAU * i / 3.0) * 0.5, 0.5, sin(TAU * i / 3.0) * 0.5), Vector3.ZERO, 6)
			b.solid(1.4, 1.4, 1.4, Vector3(0, 0.7, 0))
		"hittite_palace":
			a.box("stone", 0.9, 1.4, 2.4, Vector3(0, 0.9, 0)) # aslan heykeli
			a.ball("stone", 0.62, 1.3, Vector3(0, 1.8, -1.3))
			for z in [-0.9, 0.9]:
				a.box("stone", 0.8, 0.8, 0.4, Vector3(0, 0.4, z))
			a.solid(1.2, 2.0, 3.2, Vector3(0, 1.0, -0.3))
			for p in [Vector3(-0.6, 0, 0), Vector3(0.6, 0, 0.2), Vector3(0, 0, -0.8)]: # tahıl küpleri
				b.ball("wall2", 0.5, 1.4, p + Vector3(0, 0.7, 0))
				b.cyl("wall2", 0.32, 0.28, 0.2, p + Vector3(0, 1.45, 0))
			b.solid(2.2, 1.5, 1.8, Vector3(0, 0.75, -0.2))
		"seljuk_caravanserai":
			_cart(a, "straw")
			b.box("stone", 2.6, 0.7, 1.2, Vector3(0, 0.35, 0)) # çeşme yalağı
			b.box("wall", 2.0, 2.4, 0.5, Vector3(0, 1.2, 0.6))
			b.arch("accent", 1.0, 1.0, Vector3(0, 1.2, 0.33), 0.06)
			b.box("water", 2.2, 0.06, 0.8, Vector3(0, 0.71, -0.1))
			b.solid(2.6, 2.4, 1.6, Vector3(0, 1.2, 0.2))
		"maya_pyramid":
			a.box("stone", 1.1, 3.0, 0.5, Vector3(0, 1.5, 0)) # stel ve sunak
			a.box("accent", 0.8, 1.0, 0.54, Vector3(0, 2.2, 0))
			a.cyl("stone", 0.8, 0.8, 0.5, Vector3(0, 0.25, -1.4))
			a.solid(1.4, 3.0, 2.6, Vector3(0, 1.5, -0.7))
			for i in range(6):
				var t := TAU * float(i) / 6.0
				b.box("leaf", 1.6, 0.06, 0.5, Vector3(cos(t) * 0.7, 0.6, -sin(t) * 0.7), Vector3(0, rad_to_deg(t), 28))
		"andalusian_noria":
			a.cyl("wall", 1.3, 1.4, 0.7, Vector3(0, 0.35, 0), Vector3.ZERO, 8) # sekizgen şadırvan
			a.cyl("water", 1.1, 1.1, 0.06, Vector3(0, 0.71, 0), Vector3.ZERO, 8)
			a.cyl("white", 0.5, 0.15, 0.9, Vector3(0, 1.1, 0))
			a.cyl("accent", 1.42, 1.42, 0.2, Vector3(0, 0.5, 0), Vector3.ZERO, 8)
			a.solid(2.6, 1.4, 2.6, Vector3(0, 0.7, 0))
			for x in [-0.8, 0.8]:
				b.cyl("roof", 0.45, 0.3, 0.7, Vector3(x, 0.35, 0))
				b.ball("leaf", 0.6, 1.0, Vector3(x, 1.1, 0))
				b.ball("accent", 0.14, 0.28, Vector3(x + 0.3, 1.4, -0.3))
			b.solid(2.4, 1.4, 1.0, Vector3(0, 0.7, 0))
		"ottoman_divan":
			a.box("stone", 2.6, 3.0, 1.2, Vector3(0, 1.5, 0.4)) # meydan çeşmesi
			a.hip("accent", 3.8, 0.9, 2.6, Vector3(0, 3.4, 0.2))
			a.arch("white", 1.4, 1.4, Vector3(0, 1.3, -0.23), 0.06)
			a.box("stone", 1.8, 0.6, 0.8, Vector3(0, 0.3, -0.6))
			a.box("water", 1.5, 0.05, 0.5, Vector3(0, 0.61, -0.6))
			a.solid(2.6, 3.0, 2.2, Vector3(0, 1.5, 0))
			_cart(b, "wood")
		"anatolian_farm":
			_cart(a, "straw")
			b.ball("straw", 1.0, 2.4, Vector3(0, 0.7, 0))
			b.solid(1.8, 1.8, 1.8, Vector3(0, 0.9, 0))
		"rail_station_1877":
			for p in [Vector3(-0.6, 0.45, 0), Vector3(0.6, 0.45, 0.1), Vector3(0, 1.3, 0)]:
				a.box("wood", 1.0, 0.85, 0.9, p)
			a.solid(2.4, 1.7, 1.1, Vector3(0, 0.85, 0))
			b.cyl("accent", 0.09, 0.13, 3.2, Vector3(0, 1.6, 0), Vector3.ZERO, 8) # gaz lambası
			b.box("glow", 0.36, 0.5, 0.36, Vector3(0, 3.4, 0))
			b.hip("accent", 0.6, 0.3, 0.6, Vector3(0, 3.8, 0))
			b.box("wood", 2.0, 0.1, 0.6, Vector3(0, 0.55, -0.9))
			for x in [-0.8, 0.8]:
				b.box("accent", 0.1, 0.55, 0.5, Vector3(x, 0.27, -0.9))
			b.solid(2.0, 1.0, 1.4, Vector3(0, 0.5, -0.5))
		"modern_dam", "coastal_desalination":
			_car(a, "accent")
			_car(b, "white")
		_:
			a.box("wood", 3.0, 0.7, 1.2, Vector3(0, 0.35, 0)) # yükseltilmiş yatak
			for i in range(5):
				a.ball("leaf", 0.35, 0.7, Vector3(-1.2 + 0.6 * float(i), 0.95, 0))
				a.ball("accent" if i % 2 == 0 else "fruit", 0.1, 0.2, Vector3(-1.2 + 0.6 * float(i), 1.3, -0.1))
			a.solid(3.0, 1.2, 1.2, Vector3(0, 0.6, 0))
			b.cyl("accent", 0.7, 0.7, 1.7, Vector3(0, 0.95, 0)) # yağmur suyu deposu
			b.box("wood", 1.6, 0.15, 1.6, Vector3(0, 0.07, 0))
			b.cyl("metal", 0.06, 0.06, 1.2, Vector3(0.75, 0.6, 0), Vector3.ZERO, 6)
			b.solid(1.6, 1.8, 1.6, Vector3(0, 0.9, 0))
	return [a, b]


static func _cart(k: Kit, load_mat: String) -> void:
	k.box("wood", 1.5, 0.12, 2.6, Vector3(0, 0.8, 0))
	for x in [-0.75, 0.75]:
		k.box("wood", 0.08, 0.5, 2.6, Vector3(x, 1.05, 0))
		k.cyl("wood", 0.62, 0.62, 0.12, Vector3(x * 1.2, 0.62, 0.3), Vector3(0, 0, 90))
		k.box("wood", 0.1, 0.1, 1.8, Vector3(x * 0.7, 0.75, -2.0))
	k.ball(load_mat, 0.7, 1.2, Vector3(0, 1.2, 0.1), Vector3(1.0, 1.0, 1.6))
	k.solid(1.9, 1.7, 3.0, Vector3(0, 0.85, 0))


static func _car(k: Kit, body: String) -> void:
	k.box(body, 1.8, 0.65, 4.0, Vector3(0, 0.65, 0))
	k.box("glass", 1.6, 0.6, 2.1, Vector3(0, 1.25, 0.2))
	k.box(body, 1.62, 0.1, 1.9, Vector3(0, 1.58, 0.2))
	for x in [-0.85, 0.85]:
		for z in [-1.25, 1.25]:
			k.cyl("dark", 0.34, 0.34, 0.24, Vector3(x, 0.34, z), Vector3(0, 0, 90))
	for x in [-0.6, 0.6]:
		k.box("glow", 0.3, 0.16, 0.06, Vector3(x, 0.72, -2.02))
	k.solid(1.9, 1.7, 4.1, Vector3(0, 0.85, 0))


# =============================================================================
# YERLEŞTİRME
# =============================================================================
static func _spawn(parent: Node3D, kit: Kit, mats: Dictionary, xforms: Array, layer: int, node_name: String) -> void:
	if xforms.is_empty() or kit.tools.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = kit.build(mats)
	mm.instance_count = xforms.size()
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = layer
	body.collision_mask = 0
	parent.add_child(body)
	for i in range(xforms.size()):
		var xf: Transform3D = xforms[i]
		mm.set_instance_transform(i, xf)
		var s := xf.basis.get_scale()
		for sd in kit.solids:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = sd[0] * s
			cs.shape = bs
			cs.transform = Transform3D(xf.basis.orthonormalized(), xf * (sd[1] as Vector3))
			body.add_child(cs)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	body.add_child(mi)


static func _at(theme: String, x: float, z: float, yaw: float = 0.0, scl: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scl), Vector3(x, WorldBuilder3D.sample_height(x, z, theme) - 0.05, z))


## Bütün mahalle, ağaç ve sokak eşyalarını kurar.
static func build_city(parent: Node3D, theme: String, layout: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "DonemMimarisi"
	parent.add_child(root)
	window_mats.clear()
	var mats := _mats(theme)
	var lit := _lit(mats)
	var look := get_look(theme)
	var rng := RandomNumberGenerator.new()
	rng.seed = theme.hash() + 90210
	var coastal: bool = layout.get("coastal", false)
	var river: bool = layout.get("has_river", false)
	var taken: Array[Vector2] = []

	# Mahalleler: evler en yakın caddeye bakar
	var kits := house_kits(theme)
	var lots: Array = []
	for i in range(kits.size()):
		lots.append([])
	for gx in range(-4, 5):
		for gz in range(-4, 5):
			var x := float(gx) * 18.5 + rng.randf_range(-2.8, 2.8)
			var z := float(gz) * 18.5 + rng.randf_range(-2.8, 2.8)
			if gx == 0 or gz == 0 or (coastal and x < -36.0) or (river and absf(z + 2.0) < 13.0):
				continue
			if CityArchitect3D._is_near_key_zone(Vector2(x, z), layout, 17.0) or _hits_landmark(theme, x, z):
				continue
			var yaw := (0.0 if z > 0.0 else PI) if absf(z) < absf(x) else (PI * 0.5 if x > 0.0 else -PI * 0.5)
			var roll := rng.randf()
			var v := 0 if roll < 0.52 else (1 if roll < 0.80 or kits.size() < 3 else 2)
			lots[v].append(_at(theme, x, z, yaw + rng.randf_range(-0.07, 0.07), rng.randf_range(0.92, 1.12)))
			taken.append(Vector2(x, z))
	for i in range(kits.size()):
		_spawn(root, kits[i], lit, lots[i], 1, "Mahalle%d" % i)

	# Ağaçlar
	var trees: Array = []
	for _i in range(70 if theme == "maya_pyramid" else 34):
		var p := Vector2(rng.randf_range(-86, 86), rng.randf_range(-86, 86))
		if (coastal and p.x < -44.0) or (river and absf(p.y + 2.0) < 11.0) or absf(p.x) < 9.0 or absf(p.y) < 9.0:
			continue
		if CityArchitect3D._is_near_key_zone(p, layout, 15.0) or taken.any(func(t): return t.distance_to(p) < 7.5):
			continue
		trees.append(_at(theme, p.x, p.y, rng.randf() * TAU, rng.randf_range(0.9, 1.4)))
	_spawn(root, _plant_kit(look["tree"]), mats, trees, LAYER_SMALL, "Agaclar")

	# Ana bulvar dizisi
	var row: Array = []
	for z in [-72.0, -62.0, -52.0, -42.0, -32.0, -23.0, -14.0, 14.0, 23.0, 32.0, 42.0, 52.0, 62.0, 72.0]:
		if river and absf(z + 2.0) < 11.0:
			continue
		for x in [-4.6, 4.6]:
			if not CityArchitect3D._is_near_key_zone(Vector2(x, z), layout, 9.0):
				row.append(_at(theme, x, z))
	_spawn(root, _plant_kit(look["row"]), mats, row, LAYER_SMALL, "BulvarDizisi")

	# Sokak eşyaları
	var props := _prop_kits(theme)
	var spots: Array = [[], []]
	var n := 0
	for s in [-66.0, -47.0, -28.0, 28.0, 47.0, 66.0]:
		for p in [Vector2(7.6, s), Vector2(-7.6, s), Vector2(s, 7.8), Vector2(s, -7.8)]:
			n += 1
			if (coastal and p.x < -40.0) or (river and absf(p.y + 2.0) < 9.5) or n % 3 == 0:
				continue
			if CityArchitect3D._is_near_key_zone(p, layout, 14.0) or taken.any(func(t): return t.distance_to(p) < 7.0):
				continue
			var yaw := (PI * 0.5 if p.x > 0.0 else -PI * 0.5) if absf(p.x) < absf(p.y) else (0.0 if p.y > 0.0 else PI)
			if look["road"] == "asphalt": # arabalar yola paralel park eder
				yaw += PI * 0.5
			spots[n % 2].append(_at(theme, p.x, p.y, yaw))
	for i in range(2):
		_spawn(root, props[i], mats, spots[i], LAYER_SMALL, "SokakEsyasi%d" % i)


static func _hits_landmark(theme: String, x: float, z: float) -> bool:
	var marks: Array = []
	match theme:
		"maya_pyramid": marks = [Vector2(-36, -52), Vector2(48, -48), Vector2(54, 42)]
		"regenerative_biofarm": marks = [Vector2(-44, -44), Vector2(-28, -44), Vector2(42, -38), Vector2(54, -38), Vector2(-52, 34), Vector2(44, 44)]
		"rail_station_1877": marks = [Vector2(46, 18), Vector2(-64, z)]
		"anatolian_farm": marks = [Vector2(-48, -72), Vector2(-24, -72), Vector2(28, -72), Vector2(52, -72)]
	return marks.any(func(m): return m.distance_to(Vector2(x, z)) < 11.0)


static func build_home(house_body: Node3D, theme: String) -> void:
	var kit: Kit = house_kits(theme)[0]
	_spawn(house_body, kit, _lit(_mats(theme)), [Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.6))], 1, "KarakterEvi")


static func build_monument(parent: Node3D, theme: String) -> void:
	_spawn(parent, _monument(theme), _lit(_mats(theme)), [Transform3D.IDENTITY], 1, "MeydanAniti")


## Pazar tezgâhının üstündeki mallar (tezgâh üstü y = 0.9)
static func build_goods(parent: Node3D, trade: String, theme: String) -> void:
	var k := Kit.new()
	for i in range(6):
		var x := -1.05 + 0.42 * float(i)
		var z := 0.22 if i % 2 == 0 else -0.24
		match trade:
			"balik":
				k.ball("metal", 0.10, 0.5, Vector3(x, 0.98, 0), Vector3(0.7, 0.35, 1.7))
				k.box("wood", 0.36, 0.05, 0.9, Vector3(x, 0.92, 0))
			"tahil":
				k.ball("straw", 0.17, 0.26, Vector3(x, 1.0, z), Vector3(1.2, 0.9, 1.0))
				k.ball("wall2", 0.24, 0.5, Vector3(x, 0.2, 0.92))
			"su":
				k.ball("roof", 0.16, 0.5, Vector3(x, 1.12, z))
				k.cyl("roof", 0.07, 0.06, 0.16, Vector3(x, 1.4, z), Vector3.ZERO, 10)
			"tohum":
				k.cyl("roof", 0.13, 0.09, 0.2, Vector3(x, 1.0, z), Vector3.ZERO, 10)
				k.ball("leaf", 0.17, 0.36, Vector3(x, 1.24, z))
			"yapi":
				k.box("stone", 0.36, 0.16, 0.24, Vector3(x, 0.98, z))
				k.box("stone", 0.36, 0.16, 0.24, Vector3(x, 1.15, 0.0))
			_:
				k.box("metal", 0.08, 0.05, 0.62, Vector3(x, 0.94, 0))
				k.box("wood", 0.22, 0.09, 0.14, Vector3(x, 0.96, 0.3))
	_spawn(parent, k, _mats(theme), [Transform3D.IDENTITY], 0, "Mallar")


static func build_work(parent: Node3D, theme: String) -> bool:
	var kit := _work_kit(theme)
	_spawn(parent, kit, _mats(theme), [Transform3D.IDENTITY], 1, "IsSahasi")
	return not kit.tools.is_empty()
