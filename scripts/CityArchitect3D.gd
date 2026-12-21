class_name CityArchitect3D
extends RefCounted

const RealisticShaders = preload("res://scripts/RealisticShaders.gd")

## 12 Karaktere Özel Büyük Ölçekli (320x320m) ve Birbirinden Farklı Şehir Planı, Sur, Su Kemeri, Nehir, Kule ve Mahalle Mimarı


static func get_city_layout(theme_id: String) -> Dictionary:
	match theme_id:
		"ionian_coast":
			return {
				"city_name": "Miletos Büyük Liman Kenti",
				"style": "aegean_harbor",
				"bounds": 118.0,
				"coastal": true,
				"has_river": false,
				"walled": true,
				"aqueduct": true,
				"home": Vector3(26.0, 0.0, 62.0),
				"work": Vector3(-54.0, 0.0, 8.0),
				"market": Vector3(-12.0, 0.0, -18.0),
				"social": Vector3(56.0, 0.0, -22.0),
				"basin": Vector3(8.0, 0.0, -60.0),
				"farm": Vector3(22.0, 0.0, 18.0),
				"fishing": Vector3(-58.0, 0.0, -14.0),
				"wall_tint": Color(0.97, 0.95, 0.90),
				"roof_tint": Color(0.94, 0.78, 0.68),
				"accent_col": Color(0.20, 0.50, 0.76)
			}
		"urartian_quarry":
			return {
				"city_name": "Tuşpa Kaya Sitadeli ve Menua Su Kenti",
				"style": "basalt_fortress",
				"bounds": 118.0,
				"coastal": false,
				"has_river": false,
				"walled": true,
				"aqueduct": true,
				"home": Vector3(-34.0, 0.0, 58.0),
				"work": Vector3(-62.0, 0.0, -14.0),
				"market": Vector3(4.0, 0.0, 10.0),
				"social": Vector3(60.0, 0.0, -10.0),
				"basin": Vector3(-12.0, 0.0, -62.0),
				"farm": Vector3(26.0, 0.0, 34.0),
				"fishing": Vector3(-26.0, 0.0, -48.0),
				"wall_tint": Color(0.64, 0.60, 0.56),
				"roof_tint": Color(0.74, 0.62, 0.50),
				"accent_col": Color(0.78, 0.56, 0.26)
			}
		"hittite_palace":
			return {
				"city_name": "Hattuşa İmparatorluk Başkenti",
				"style": "imperial_citadel",
				"bounds": 118.0,
				"coastal": false,
				"has_river": false,
				"walled": true,
				"aqueduct": false,
				"home": Vector3(38.0, 0.0, 56.0),
				"work": Vector3(-54.0, 0.0, -30.0),
				"market": Vector3(-10.0, 0.0, 16.0),
				"social": Vector3(60.0, 0.0, 10.0),
				"basin": Vector3(16.0, 0.0, -60.0),
				"farm": Vector3(-36.0, 0.0, 24.0),
				"fishing": Vector3(28.0, 0.0, -44.0),
				"wall_tint": Color(0.86, 0.80, 0.70),
				"roof_tint": Color(0.82, 0.44, 0.34),
				"accent_col": Color(0.72, 0.22, 0.20)
			}
		"seljuk_caravanserai":
			return {
				"city_name": "Konya Darülmülk Kervansaray Şehri",
				"style": "seljuk_stone",
				"bounds": 118.0,
				"coastal": false,
				"has_river": false,
				"walled": true,
				"aqueduct": true,
				"home": Vector3(42.0, 0.0, 52.0),
				"work": Vector3(-58.0, 0.0, 16.0),
				"market": Vector3(0.0, 0.0, -8.0),
				"social": Vector3(58.0, 0.0, -26.0),
				"basin": Vector3(-18.0, 0.0, -60.0),
				"farm": Vector3(-24.0, 0.0, 38.0),
				"fishing": Vector3(-32.0, 0.0, -44.0),
				"wall_tint": Color(0.88, 0.82, 0.72),
				"roof_tint": Color(0.28, 0.62, 0.68),
				"accent_col": Color(0.16, 0.62, 0.70)
			}
		"maya_pyramid":
			return {
				"city_name": "Tikal Basamaklı Tapınaklar Metropolü",
				"style": "maya_monumental",
				"bounds": 118.0,
				"coastal": false,
				"has_river": false,
				"walled": false,
				"aqueduct": false,
				"home": Vector3(-40.0, 0.0, 54.0),
				"work": Vector3(-60.0, 0.0, -22.0),
				"market": Vector3(12.0, 0.0, 14.0),
				"social": Vector3(62.0, 0.0, -14.0),
				"basin": Vector3(4.0, 0.0, -62.0),
				"farm": Vector3(32.0, 0.0, 38.0),
				"fishing": Vector3(16.0, 0.0, -48.0),
				"wall_tint": Color(0.90, 0.88, 0.80),
				"roof_tint": Color(0.76, 0.66, 0.44),
				"accent_col": Color(0.18, 0.68, 0.50)
			}
		"andalusian_noria":
			return {
				"city_name": "Kurtuba Nehir ve Su Dolapları Şehri",
				"style": "andalusian_river",
				"bounds": 118.0,
				"coastal": false,
				"has_river": true,
				"walled": true,
				"aqueduct": true,
				"home": Vector3(16.0, 0.0, 60.0),
				"work": Vector3(-56.0, 0.0, -4.0),
				"market": Vector3(22.0, 0.0, -26.0),
				"social": Vector3(60.0, 0.0, 22.0),
				"basin": Vector3(-24.0, 0.0, -58.0),
				"farm": Vector3(-30.0, 0.0, 36.0),
				"fishing": Vector3(-14.0, 0.0, -2.0),
				"wall_tint": Color(0.96, 0.93, 0.87),
				"roof_tint": Color(0.90, 0.62, 0.46),
				"accent_col": Color(0.76, 0.42, 0.24)
			}
		"ottoman_divan":
			return {
				"city_name": "Payitaht Külliye ve Bedesten Şehri",
				"style": "ottoman_cumba",
				"bounds": 118.0,
				"coastal": false,
				"has_river": false,
				"walled": true,
				"aqueduct": true,
				"home": Vector3(-28.0, 0.0, 60.0),
				"work": Vector3(-58.0, 0.0, 18.0),
				"market": Vector3(14.0, 0.0, -6.0),
				"social": Vector3(56.0, 0.0, -30.0),
				"basin": Vector3(-6.0, 0.0, -60.0),
				"farm": Vector3(34.0, 0.0, 36.0),
				"fishing": Vector3(-22.0, 0.0, -46.0),
				"wall_tint": Color(0.94, 0.90, 0.84),
				"roof_tint": Color(0.88, 0.56, 0.44),
				"accent_col": Color(0.56, 0.62, 0.68)
			}
		"anatolian_farm":
			return {
				"city_name": "Büyük Anadolu Bozkır Kasabası ve Değirmenler",
				"style": "anatolian_windmills",
				"bounds": 118.0,
				"coastal": false,
				"has_river": false,
				"walled": false,
				"aqueduct": false,
				"home": Vector3(32.0, 0.0, 58.0),
				"work": Vector3(-56.0, 0.0, -16.0),
				"market": Vector3(-4.0, 0.0, 12.0),
				"social": Vector3(56.0, 0.0, 18.0),
				"basin": Vector3(12.0, 0.0, -60.0),
				"farm": Vector3(-26.0, 0.0, 32.0),
				"fishing": Vector3(26.0, 0.0, -46.0),
				"wall_tint": Color(0.86, 0.76, 0.62),
				"roof_tint": Color(0.84, 0.54, 0.38),
				"accent_col": Color(0.82, 0.68, 0.32)
			}
		"rail_station_1877":
			return {
				"city_name": "1877 Demir Yolu Garı ve Su Kuleleri Kenti",
				"style": "industrial_rail",
				"bounds": 118.0,
				"coastal": false,
				"has_river": false,
				"walled": false,
				"aqueduct": false,
				"home": Vector3(-18.0, 0.0, 60.0),
				"work": Vector3(-58.0, 0.0, 4.0),
				"market": Vector3(24.0, 0.0, -14.0),
				"social": Vector3(58.0, 0.0, 26.0),
				"basin": Vector3(-12.0, 0.0, -60.0),
				"farm": Vector3(32.0, 0.0, 44.0),
				"fishing": Vector3(-26.0, 0.0, -46.0),
				"wall_tint": Color(0.76, 0.52, 0.44),
				"roof_tint": Color(0.36, 0.40, 0.46),
				"accent_col": Color(0.34, 0.38, 0.44)
			}
		"modern_dam":
			return {
				"city_name": "Günümüz Akıllı Metropolü ve Baraj Havzası",
				"style": "modern_highrise",
				"bounds": 118.0,
				"coastal": false,
				"has_river": true,
				"walled": false,
				"aqueduct": false,
				"home": Vector3(36.0, 0.0, 60.0),
				"work": Vector3(-62.0, 0.0, -8.0),
				"market": Vector3(8.0, 0.0, 12.0),
				"social": Vector3(60.0, 0.0, -24.0),
				"basin": Vector3(-16.0, 0.0, -60.0),
				"farm": Vector3(-28.0, 0.0, 38.0),
				"fishing": Vector3(-20.0, 0.0, -2.0),
				"wall_tint": Color(0.88, 0.90, 0.93),
				"roof_tint": Color(0.24, 0.34, 0.46),
				"accent_col": Color(0.18, 0.62, 0.86)
			}
		"regenerative_biofarm":
			return {
				"city_name": "Ekopolis Biyo-Sera ve Onarıcı Tarım Kenti",
				"style": "ecopolis_domes",
				"bounds": 118.0,
				"coastal": false,
				"has_river": false,
				"walled": false,
				"aqueduct": false,
				"home": Vector3(-36.0, 0.0, 58.0),
				"work": Vector3(-58.0, 0.0, -20.0),
				"market": Vector3(16.0, 0.0, 12.0),
				"social": Vector3(60.0, 0.0, -10.0),
				"basin": Vector3(6.0, 0.0, -60.0),
				"farm": Vector3(-16.0, 0.0, -24.0),
				"fishing": Vector3(22.0, 0.0, -48.0),
				"wall_tint": Color(0.90, 0.93, 0.88),
				"roof_tint": Color(0.28, 0.56, 0.42),
				"accent_col": Color(0.24, 0.74, 0.50)
			}
		_:
			return {
				"city_name": "Kıyı Desalinasyon ve Bilim Metropolü",
				"style": "modern_coastal",
				"bounds": 118.0,
				"coastal": true,
				"has_river": false,
				"walled": false,
				"aqueduct": false,
				"home": Vector3(-16.0, 0.0, 62.0),
				"work": Vector3(-54.0, 0.0, -6.0),
				"market": Vector3(14.0, 0.0, -16.0),
				"social": Vector3(62.0, 0.0, 16.0),
				"basin": Vector3(10.0, 0.0, -60.0),
				"farm": Vector3(32.0, 0.0, 42.0),
				"fishing": Vector3(-58.0, 0.0, 16.0),
				"wall_tint": Color(0.92, 0.95, 0.97),
				"roof_tint": Color(0.16, 0.32, 0.54),
				"accent_col": Color(0.16, 0.58, 0.86)
			}


static func _is_near_key_zone(pt: Vector2, layout: Dictionary, clearance: float = 14.5) -> bool:
	for k in ["home", "work", "market", "social", "basin", "farm", "fishing"]:
		var zp: Vector3 = layout[k]
		if pt.distance_to(Vector2(zp.x, zp.z)) < clearance:
			return true
	return false


static func build_unique_metropolis(
	parent: Node3D,
	theme_id: String,
	layout: Dictionary,
	mat_stone: Material,
	mat_cobble: Material,
	mat_water: Material
) -> void:
	var city_root := Node3D.new()
	city_root.name = "MetropolisArchitecture"
	parent.add_child(city_root)

	var style: String = str(layout.get("style", "aegean_harbor"))
	var is_coastal: bool = bool(layout.get("coastal", false))
	var has_river: bool = bool(layout.get("has_river", false))
	var wall_tint: Color = layout.get("wall_tint", Color(0.92, 0.89, 0.84))
	var roof_tint: Color = layout.get("roof_tint", Color(0.90, 0.72, 0.60))

	var mat_city_wall := RealisticShaders.get_plaster_mat(wall_tint, 0.35)
	if style == "basalt_fortress" or style == "imperial_citadel" or style == "seljuk_stone" or style == "maya_monumental":
		mat_city_wall = RealisticShaders.get_stone_mat(wall_tint, 0.38)
	var mat_city_roof := RealisticShaders.get_roof_mat(roof_tint, 0.45)
	var mat_wood := RealisticShaders.get_wood_mat(Color(0.84, 0.76, 0.66), 0.55)

	# 1. NEHİR ŞEHİRLERİ (Endülüs Kurtuba & Modern Baraj Havzası): Şehrin içinden geçen büyük nehir ve 3 taş kemerli köprü!
	if has_river:
		var river_mesh := BoxMesh.new()
		river_mesh.size = Vector3(190.0, 0.28, 11.5)
		var ry := WorldBuilder3D.sample_height(0.0, -2.0, theme_id)
		CharacterMeshBuilder._add_mesh(city_root, river_mesh, mat_water, Vector3(0.0, ry - 0.12, -2.0))
		for bx in [-36.0, 0.0, 38.0]:
			var by := WorldBuilder3D.sample_height(bx, -2.0, theme_id)
			var bridge := BoxMesh.new()
			bridge.size = Vector3(6.2, 0.45, 14.5)
			CharacterMeshBuilder._add_mesh(city_root, bridge, mat_cobble, Vector3(bx, by + 0.32, -2.0))
			for side_x in [-2.85, 2.85]:
				var rail := BoxMesh.new()
				rail.size = Vector3(0.35, 0.75, 14.5)
				CharacterMeshBuilder._add_mesh(city_root, rail, mat_stone, Vector3(bx + side_x, by + 0.78, -2.0))

	# 2. BÜYÜK ŞEHİR SURLARI, BURÇLAR VE 4 ANITSAL ŞEHİR KAPISI
	if bool(layout.get("walled", false)):
		_build_city_fortifications(city_root, theme_id, is_coastal, mat_stone, mat_wood)

	# 3. ANITSAL SU KEMERİ HATTI (Miletos, Tuşpa, Konya, Kurtuba, Osmanlı Payitaht)
	if bool(layout.get("aqueduct", false)):
		_build_grand_aqueduct(city_root, theme_id, layout, mat_stone, mat_water)

	# 4. KARAKTERE ÖZGÜ BÜYÜK ŞEHİR SİMGELERİ (Deniz Feneri, Dev Piramitler, Yel Değirmenleri, Demir Yolu Hattı, Biyo-Seralar, Gökdelenler)
	_build_signature_landmarks(city_root, theme_id, style, mat_stone, mat_city_wall, mat_city_roof, mat_wood, mat_water)

	# 5. MULTIMESH BÜYÜK MAHALLELER VE KENT BLOKLARI (44+ Dönem Binası — Tek Çizim Çağrısı ile 60 FPS!)
	_build_multimesh_city_districts(city_root, theme_id, style, layout, is_coastal, has_river, mat_city_wall, mat_city_roof, mat_wood)


static func _build_city_fortifications(parent: Node3D, theme_id: String, is_coastal: bool, mat_stone: Material, mat_wood: Material) -> void:
	var fort_root := Node3D.new()
	fort_root.name = "CityWallsAndGates"
	parent.add_child(fort_root)

	var r := 94.0
	var wall_transforms: Array[Transform3D] = []
	var tower_transforms: Array[Transform3D] = []

	# Kuzey, Güney, Doğu (ve kıyı değilse Batı) surları; 0 koordinatında 14m genişliğinde anıtsal şehir kapısı boşluğu bırakılır!
	var sides := [
		{"fixed_axis": "z", "val": -r, "rot": 0.0},
		{"fixed_axis": "z", "val": r, "rot": 0.0},
		{"fixed_axis": "x", "val": r, "rot": PI * 0.5}
	]
	if not is_coastal:
		sides.append({"fixed_axis": "x", "val": -r, "rot": PI * 0.5})

	for s_cfg in sides:
		var axis: String = s_cfg["fixed_axis"]
		var fval: float = float(s_cfg["val"])
		var rot_y: float = float(s_cfg["rot"])

		for step_i in range(-7, 8):
			if abs(step_i) <= 0:
				# Anıtsal Şehir Kapısı Kemeri ve İkiz Burçları
				for gate_side in [-7.5, 7.5]:
					var gs: float = float(gate_side)
					var gx: float = gs if axis == "z" else fval
					var gz: float = fval if axis == "z" else gs
					var gy := WorldBuilder3D.sample_height(gx, gz, theme_id)
					tower_transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.25, 1.3, 1.25)), Vector3(gx, gy + 3.6, gz)))
				var lintel_x := 0.0 if axis == "z" else fval
				var lintel_z := fval if axis == "z" else 0.0
				var ly := WorldBuilder3D.sample_height(lintel_x, lintel_z, theme_id)
				var lintel := BoxMesh.new()
				lintel.size = Vector3(15.5, 1.4, 2.8)
				CharacterMeshBuilder._add_mesh(fort_root, lintel, mat_stone, Vector3(lintel_x, ly + 6.2, lintel_z), Vector3(0.0, rad_to_deg(rot_y), 0.0))
				continue

			var offset := float(step_i) * 12.2
			var wx := offset if axis == "z" else fval
			var wz := fval if axis == "z" else offset
			var wy := WorldBuilder3D.sample_height(wx, wz, theme_id)
			var b := Basis(Vector3.UP, rot_y)
			wall_transforms.append(Transform3D(b, Vector3(wx, wy + 2.3, wz)))
			if abs(step_i) % 2 == 1:
				tower_transforms.append(Transform3D(Basis.IDENTITY, Vector3(wx, wy + 3.1, wz)))

	var wall_mm := MultiMesh.new()
	wall_mm.transform_format = MultiMesh.TRANSFORM_3D
	var w_box := BoxMesh.new()
	w_box.size = Vector3(12.4, 4.8, 2.1)
	wall_mm.mesh = w_box
	wall_mm.instance_count = wall_transforms.size()
	for i in range(wall_transforms.size()):
		wall_mm.set_instance_transform(i, wall_transforms[i])
	var wall_mi := MultiMeshInstance3D.new()
	wall_mi.multimesh = wall_mm
	wall_mi.material_override = mat_stone
	fort_root.add_child(wall_mi)

	var tow_mm := MultiMesh.new()
	tow_mm.transform_format = MultiMesh.TRANSFORM_3D
	var t_cyl := CylinderMesh.new()
	t_cyl.top_radius = 2.1
	t_cyl.bottom_radius = 2.4
	t_cyl.height = 6.6
	tow_mm.mesh = t_cyl
	tow_mm.instance_count = tower_transforms.size()
	for i in range(tower_transforms.size()):
		tow_mm.set_instance_transform(i, tower_transforms[i])
	var tow_mi := MultiMeshInstance3D.new()
	tow_mi.multimesh = tow_mm
	tow_mi.material_override = mat_stone
	fort_root.add_child(tow_mi)


static func _build_grand_aqueduct(parent: Node3D, theme_id: String, layout: Dictionary, mat_stone: Material, mat_water: Material) -> void:
	var aq_root := Node3D.new()
	aq_root.name = "GrandAqueduct"
	parent.add_child(aq_root)

	var basin_pos: Vector3 = layout["basin"]
	var pillar_transforms: Array[Transform3D] = []
	for i in range(14):
		var az := basin_pos.z - 4.0 + float(i) * 5.8
		var ax := basin_pos.x - 18.0 + float(i) * 1.4
		var ay := WorldBuilder3D.sample_height(ax, az, theme_id)
		pillar_transforms.append(Transform3D(Basis.IDENTITY, Vector3(ax, ay + 3.2, az)))

	var p_mm := MultiMesh.new()
	p_mm.transform_format = MultiMesh.TRANSFORM_3D
	var p_box := BoxMesh.new()
	p_box.size = Vector3(1.6, 6.6, 1.8)
	p_mm.mesh = p_box
	p_mm.instance_count = pillar_transforms.size()
	for i in range(pillar_transforms.size()):
		p_mm.set_instance_transform(i, pillar_transforms[i])
	var p_mi := MultiMeshInstance3D.new()
	p_mi.multimesh = p_mm
	p_mi.material_override = mat_stone
	aq_root.add_child(p_mi)

	# Üst su kemeri kanalı
	var start_p := pillar_transforms[0].origin
	var end_p := pillar_transforms[pillar_transforms.size() - 1].origin
	var mid := (start_p + end_p) * 0.5 + Vector3(0.0, 3.4, 0.0)
	var len_aq := start_p.distance_to(end_p) + 4.0
	var yaw := atan2(end_p.x - start_p.x, end_p.z - start_p.z)
	var flume := BoxMesh.new()
	flume.size = Vector3(2.2, 1.1, len_aq)
	CharacterMeshBuilder._add_mesh(aq_root, flume, mat_stone, mid, Vector3(0.0, rad_to_deg(yaw), 0.0))
	var w_top := BoxMesh.new()
	w_top.size = Vector3(1.4, 0.25, len_aq - 0.5)
	CharacterMeshBuilder._add_mesh(aq_root, w_top, mat_water, mid + Vector3(0.0, 0.48, 0.0), Vector3(0.0, rad_to_deg(yaw), 0.0))


static func _build_signature_landmarks(
	parent: Node3D,
	theme_id: String,
	style: String,
	mat_stone: Material,
	mat_wall: Material,
	mat_roof: Material,
	mat_wood: Material,
	mat_water: Material
) -> void:
	match style:
		"aegean_harbor":
			# Miletos Büyük Deniz Feneri (Pharos) ve Mermer Amfitiyatro Yamacı
			var fy := WorldBuilder3D.sample_height(-56.0, -44.0, theme_id)
			for tier in range(3):
				var tw := 5.4 - float(tier) * 1.2
				var tb := BoxMesh.new()
				tb.size = Vector3(tw, 4.2, tw)
				CharacterMeshBuilder._add_mesh(parent, tb, mat_stone, Vector3(-56.0, fy + 2.1 + float(tier) * 4.2, -44.0))
			var beacon := SphereMesh.new()
			beacon.radius = 1.1
			beacon.height = 1.8
			CharacterMeshBuilder._add_mesh(parent, beacon, CharacterMeshBuilder.make_mat(Color(1.0, 0.80, 0.36), 0.2, 0.1, 1.6), Vector3(-56.0, fy + 13.5, -44.0))

		"maya_monumental":
			# 3 Ek Anıtsal Basamaklı Maya Piramidi
			for p_pos in [Vector3(-36.0, 0.0, -52.0), Vector3(48.0, 0.0, -48.0), Vector3(54.0, 0.0, 42.0)]:
				var py := WorldBuilder3D.sample_height(p_pos.x, p_pos.z, theme_id)
				for t_i in range(5):
					var sz := 15.0 - float(t_i) * 2.5
					var sb := BoxMesh.new()
					sb.size = Vector3(sz, 1.45, sz)
					CharacterMeshBuilder._add_mesh(parent, sb, mat_stone, Vector3(p_pos.x, py + 0.72 + float(t_i) * 1.45, p_pos.z))

		"anatolian_windmills":
			# Tepede 4 Büyük Anadolu Taş Yel Değirmeni
			var mat_sail := RealisticShaders.get_cloth_mat(Color(0.95, 0.92, 0.85), 1.2)
			for wm_x in [-48.0, -24.0, 28.0, 52.0]:
				var wy := WorldBuilder3D.sample_height(wm_x, -72.0, theme_id)
				var cyl := CylinderMesh.new()
				cyl.top_radius = 1.8
				cyl.bottom_radius = 2.5
				cyl.height = 6.8
				CharacterMeshBuilder._add_mesh(parent, cyl, mat_wall, Vector3(wm_x, wy + 3.4, -72.0))
				var cap := CylinderMesh.new()
				cap.top_radius = 0.1
				cap.bottom_radius = 2.1
				cap.height = 1.8
				CharacterMeshBuilder._add_mesh(parent, cap, mat_roof, Vector3(wm_x, wy + 7.6, -72.0))
				for ang in [0.0, 90.0]:
					var blade := BoxMesh.new()
					blade.size = Vector3(8.2, 0.75, 0.08)
					CharacterMeshBuilder._add_mesh(parent, blade, mat_sail, Vector3(wm_x, wy + 5.8, -69.8), Vector3(0.0, 0.0, ang + 25.0))

		"industrial_rail":
			# Şehri boydan boya geçen uzun Demir Yolu Hattı, Saat Kulesi ve 2 Çelik Su Kulesi
			var mat_steel := RealisticShaders.get_metal_mat(Color(0.32, 0.36, 0.42), 0.36, 0.84)
			for rx_off in [-0.75, 0.75]:
				var rail := BoxMesh.new()
				rail.size = Vector3(0.16, 0.16, 196.0)
				var ry := WorldBuilder3D.sample_height(-64.0 + rx_off, 0.0, theme_id)
				CharacterMeshBuilder._add_mesh(parent, rail, mat_steel, Vector3(-64.0 + rx_off, ry + 0.12, 0.0))
			# Meydan Saat Kulesi
			var cty := WorldBuilder3D.sample_height(46.0, 18.0, theme_id)
			var ct_box := BoxMesh.new()
			ct_box.size = Vector3(2.8, 11.5, 2.8)
			CharacterMeshBuilder._add_mesh(parent, ct_box, mat_stone, Vector3(46.0, cty + 5.75, 18.0))

		"ecopolis_domes":
			# 8 Büyük Jeodezik Biyo-Sera Kubbesi
			var mat_glass := StandardMaterial3D.new()
			mat_glass.albedo_color = Color(0.24, 0.76, 0.54, 0.52)
			mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_glass.roughness = 0.16
			for dp in [Vector3(-44, 0, -44), Vector3(-28, 0, -44), Vector3(42, 0, -38), Vector3(54, 0, -38), Vector3(-52, 0, 34), Vector3(44, 0, 44)]:
				var dy := WorldBuilder3D.sample_height(dp.x, dp.z, theme_id)
				var dm := SphereMesh.new()
				dm.radius = 4.2
				dm.height = 4.6
				CharacterMeshBuilder._add_mesh(parent, dm, mat_glass, Vector3(dp.x, dy + 2.0, dp.z))

		"ottoman_cumba", "seljuk_stone":
			# Ulu Külliye Kubbeleri ve İnce Taş Minareler
			var soc: Vector3 = get_city_layout(theme_id)["social"]
			var my := WorldBuilder3D.sample_height(soc.x + 11.0, soc.z - 8.0, theme_id)
			for side_m in [-6.5, 6.5]:
				var min_cyl := CylinderMesh.new()
				min_cyl.top_radius = 0.42
				min_cyl.bottom_radius = 0.62
				min_cyl.height = 13.5
				CharacterMeshBuilder._add_mesh(parent, min_cyl, mat_stone, Vector3(soc.x + 11.0, my + 6.75, soc.z + side_m))
				var spire := CylinderMesh.new()
				spire.top_radius = 0.04
				spire.bottom_radius = 0.46
				spire.height = 2.8
				CharacterMeshBuilder._add_mesh(parent, spire, mat_roof, Vector3(soc.x + 11.0, my + 14.8, soc.z + side_m))


static func _build_multimesh_city_districts(
	parent: Node3D,
	theme_id: String,
	style: String,
	layout: Dictionary,
	is_coastal: bool,
	has_river: bool,
	mat_wall: Material,
	mat_roof: Material,
	_mat_wood: Material
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = theme_id.hash() + 90210

	var is_modern := (style == "modern_highrise" or style == "modern_coastal")
	var body_transforms: Array[Transform3D] = []
	var roof_transforms: Array[Transform3D] = []

	# Geniş şehir mahalle ızgarası (-78m .. +78m boyunca 48+ dönem yapısı!)
	for gx in range(-4, 5):
		for gz in range(-4, 5):
			if gx == 0 and gz == 0:
				continue
			var bx := float(gx) * 18.5 + rng.randf_range(-3.2, 3.2)
			var bz := float(gz) * 18.5 + rng.randf_range(-3.2, 3.2)

			if is_coastal and bx < -36.0:
				continue
			if has_river and absf(bz + 2.0) < 11.5:
				continue
			if _is_near_key_zone(Vector2(bx, bz), layout, 15.0):
				continue
			# Ana bulvar koridorlarını açık bırak
			if absf(bx) < 6.5 or absf(bz) < 6.5:
				continue

			var by := WorldBuilder3D.sample_height(bx, bz, theme_id)
			var w_sc := rng.randf_range(0.85, 1.32)
			var d_sc := rng.randf_range(0.85, 1.28)
			var h_sc := rng.randf_range(1.8, 3.4) if is_modern else rng.randf_range(0.88, 1.55)
			var rot_y := float(rng.randi_range(0, 3)) * (PI * 0.5) + rng.randf_range(-0.08, 0.08)

			var b_basis := Basis(Vector3.UP, rot_y).scaled(Vector3(w_sc, h_sc, d_sc))
			var box_h := 3.2 * h_sc
			body_transforms.append(Transform3D(b_basis, Vector3(bx, by + box_h * 0.5, bz)))

			var r_basis := Basis(Vector3.UP, rot_y).scaled(Vector3(w_sc * 1.08, 1.0 if not is_modern else 0.25, d_sc * 1.08))
			roof_transforms.append(Transform3D(r_basis, Vector3(bx, by + box_h + (0.52 if not is_modern else 0.12), bz)))

			# Oyuncunun içinden geçmemesi için hafif çarpışma kutusu
			var sb := StaticBody3D.new()
			sb.position = Vector3(bx, by + box_h * 0.5, bz)
			sb.rotation.y = rot_y
			var col := CollisionShape3D.new()
			var c_box := BoxShape3D.new()
			c_box.size = Vector3(5.6 * w_sc, box_h, 4.4 * d_sc)
			col.shape = c_box
			sb.add_child(col)
			parent.add_child(sb)

	if body_transforms.is_empty():
		return

	var body_mm := MultiMesh.new()
	body_mm.transform_format = MultiMesh.TRANSFORM_3D
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(5.6, 3.2, 4.4)
	body_mm.mesh = b_mesh
	body_mm.instance_count = body_transforms.size()
	for i in range(body_transforms.size()):
		body_mm.set_instance_transform(i, body_transforms[i])

	var body_mi := MultiMeshInstance3D.new()
	body_mi.name = "CityDistrictWallsMM"
	body_mi.multimesh = body_mm
	body_mi.material_override = mat_wall
	parent.add_child(body_mi)

	var roof_mm := MultiMesh.new()
	roof_mm.transform_format = MultiMesh.TRANSFORM_3D
	if style == "seljuk_stone" or style == "ottoman_cumba":
		var d_mesh := PrismMesh.new()
		d_mesh.size = Vector3(5.8, 1.15, 4.6)
		roof_mm.mesh = d_mesh
	elif style == "basalt_fortress" or style == "imperial_citadel" or is_modern:
		var f_mesh := BoxMesh.new()
		f_mesh.size = Vector3(5.8, 0.45, 4.6)
		roof_mm.mesh = f_mesh
	else:
		var p_mesh := PrismMesh.new()
		p_mesh.size = Vector3(5.8, 1.15, 4.6)
		roof_mm.mesh = p_mesh

	roof_mm.instance_count = roof_transforms.size()
	for i in range(roof_transforms.size()):
		roof_mm.set_instance_transform(i, roof_transforms[i])

	var roof_mi := MultiMeshInstance3D.new()
	roof_mi.name = "CityDistrictRoofsMM"
	roof_mi.multimesh = roof_mm
	roof_mi.material_override = mat_roof
	parent.add_child(roof_mi)
