class_name WorldBuilder3D
extends RefCounted

const RealisticShaders = preload("res://scripts/RealisticShaders.gd")

## Nano Banana 3 Pro Fotogerçekçi Dokulu 3D Vadi, Kesintisiz Taş Yollar, Mimari Yapılar ve Doğal Akdeniz/Anadolu Peyzaj Kurucusu


static func sample_height(x: float, z: float, theme_id: String) -> float:
	var is_coastal := (theme_id == "ionian_coast" or theme_id == "coastal_desalination")

	if is_coastal and x < -27.5:
		var sea_t := clampf((-27.5 - x) / 10.0, 0.0, 1.6)
		return -sea_t * 0.85 + sin(z * 0.14) * 0.05

	var h := sin(x * 0.075) * cos(z * 0.075) * 0.20 + sin((x + z) * 0.05) * 0.12

	var home_dist := Vector2(x * 0.72, z - 27.5).length()
	if home_dist < 15.0:
		var ht := 1.0 - (home_dist / 15.0)
		h += smoothstep(0.0, 1.0, ht) * 0.46

	var plaza_dist := Vector2((x - 26.5) * 0.8, (z - 4.0) * 0.75).length()
	if plaza_dist < 14.0:
		var pt := smoothstep(0.0, 1.0, 1.0 - plaza_dist / 14.0)
		h = lerpf(h, 0.24, pt * 0.88)

	var market_dist := Vector2(x - 10.5, z + 10.5).length()
	if market_dist < 11.5:
		var mt := smoothstep(0.0, 1.0, 1.0 - market_dist / 11.5)
		h = lerpf(h, 0.16, mt * 0.90)

	var radial := maxf(absf(x), absf(z))
	if radial > 45.0:
		var rim_t := (radial - 45.0) / 23.0
		h += rim_t * rim_t * 7.2 + sin(x * 0.16) * cos(z * 0.15) * 0.65

	return h


static func _build_smooth_terrain_mesh(theme_id: String, mat_ground: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	body.input_ray_pickable = true

	var grid_n := 48
	var half_ext := 68.0
	var step := (half_ext * 2.0) / float(grid_n)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for gz in range(grid_n):
		var z0 := -half_ext + float(gz) * step
		var z1 := z0 + step
		for gx in range(grid_n):
			var x0 := -half_ext + float(gx) * step
			var x1 := x0 + step

			var v00 := Vector3(x0, sample_height(x0, z0, theme_id), z0)
			var v10 := Vector3(x1, sample_height(x1, z0, theme_id), z0)
			var v01 := Vector3(x0, sample_height(x0, z1, theme_id), z1)
			var v11 := Vector3(x1, sample_height(x1, z1, theme_id), z1)

			var uv00 := Vector2((x0 + half_ext) * 0.10, (z0 + half_ext) * 0.10)
			var uv10 := Vector2((x1 + half_ext) * 0.10, (z0 + half_ext) * 0.10)
			var uv01 := Vector2((x0 + half_ext) * 0.10, (z1 + half_ext) * 0.10)
			var uv11 := Vector2((x1 + half_ext) * 0.10, (z1 + half_ext) * 0.10)

			st.set_uv(uv00); st.add_vertex(v00)
			st.set_uv(uv10); st.add_vertex(v10)
			st.set_uv(uv11); st.add_vertex(v11)

			st.set_uv(uv00); st.add_vertex(v00)
			st.set_uv(uv11); st.add_vertex(v11)
			st.set_uv(uv01); st.add_vertex(v01)

	st.generate_normals()
	var arr_mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.name = "TerrainMesh"
	mi.mesh = arr_mesh
	mi.material_override = mat_ground
	body.add_child(mi)

	var col := CollisionShape3D.new()
	col.shape = arr_mesh.create_trimesh_shape()
	body.add_child(col)

	return body


static func build_character_world(parent: Node3D, era_data: Dictionary, char_data: Dictionary) -> Dictionary:
	var wp: Dictionary = char_data.get("world_profile", {})
	var theme_id: String = wp.get("theme_id", "hittite_palace")
	var era_id: String = era_data.get("id", "era_1_antiquity")
	var is_coastal := (theme_id == "ionian_coast" or theme_id == "coastal_desalination")

	var ground_tint: Color = wp.get("ground_tint", Color(0.90, 0.85, 0.76))

	var mat_ground := RealisticShaders.create_terrain_material(ground_tint, is_coastal)
	var mat_stone := RealisticShaders.get_stone_mat(Color(0.92, 0.89, 0.83), 0.42)
	var mat_cobble := RealisticShaders.get_cobble_mat(Color(0.93, 0.90, 0.84), 0.34, true)
	var mat_fertile := RealisticShaders.get_fertile_soil_mat(Color(0.74, 0.66, 0.54), 0.48)
	var mat_water := RealisticShaders.create_water_material(Color(0.05, 0.25, 0.38), Color(0.13, 0.48, 0.58))
	var mat_wood := RealisticShaders.get_wood_mat(Color(0.90, 0.84, 0.76), 0.58)

	# 1. GERÇEKÇİ DOĞAL TOPRAK/KAYA/KUM ARAZİSİ
	var floor_body := _build_smooth_terrain_mesh(theme_id, mat_ground)
	parent.add_child(floor_body)

	# 2. KESİNTİSİZ ŞERİT TAŞ YOLLAR VE TAŞ KEMERLİ KÖPRÜLER (Yuvarlak pul karmaşası kaldırıldı!)
	_build_spacious_village_paths(parent, theme_id, mat_stone, mat_cobble)

	# 3. GÜNEY: KONAKLAMA MAHALLESİ VE MİMARİ EVLER (0, +27.5)
	_build_home_zone(parent, theme_id, mat_stone, mat_cobble)

	# 4. BATI: ÇALIŞMA VE ÜRETİM ALANI (-26.5, +3.0)
	_build_work_zone(parent, theme_id, mat_stone, mat_cobble, mat_fertile, mat_water)

	# 5. MERKEZ-KUZEYDOĞU: GERÇEKÇİ DOKUMA TENTELİ PAZAR MEYDANI (+10.5, -10.5)
	_build_marketplace_zone(parent, theme_id, mat_stone, mat_cobble)

	# 6. DOĞU: TOPLUMSAL MEYDAN VE ANITSAL YAPI (+26.5, +4.0)
	_build_social_zone(parent, era_id, theme_id, mat_stone, mat_cobble)

	# 7. DOĞAL AKDENİZ/ANADOLU ZEYTİN, ÇINAR VE SELVİ KORULARI + DOĞAL ÇALILAR
	var tree_canopies := _populate_spacious_landscape(parent, era_id, theme_id, mat_stone)

	# 8. TAŞ SULAMA ARK KANALLARI VE AHŞAP ÇERÇEVELİ GERÇEKÇİ TARLA PARSELLERİ
	var canal_root := Node3D.new()
	canal_root.name = "IrrigationCanals"
	parent.add_child(canal_root)

	var canal_waters: Array[MeshInstance3D] = []
	var mat_bed := RealisticShaders.get_stone_mat(Color(0.54, 0.50, 0.45), 0.60)

	# Kuzey Sarnıç (-1.0, -23.5) -> Merkez (-1.0, +4.0) kesintisiz taş su arkı
	for seg in range(15):
		var cz := -23.5 + float(seg) * 1.9
		var cy := sample_height(-1.0, cz, theme_id)
		var wall_b := BoxMesh.new()
		wall_b.size = Vector3(0.24, 0.24, 1.96)
		CharacterMeshBuilder._add_mesh(canal_root, wall_b, mat_stone, Vector3(-1.95, cy + 0.10, cz))
		CharacterMeshBuilder._add_mesh(canal_root, wall_b, mat_stone, Vector3(-0.05, cy + 0.10, cz))
		var bed := BoxMesh.new()
		bed.size = Vector3(1.68, 0.06, 1.96)
		CharacterMeshBuilder._add_mesh(canal_root, bed, mat_bed, Vector3(-1.0, cy + 0.02, cz))
		var wm := BoxMesh.new()
		wm.size = Vector3(1.64, 0.14, 1.96)
		var w_inst := CharacterMeshBuilder._add_mesh(canal_root, wm, mat_water, Vector3(-1.0, cy + 0.07, cz))
		w_inst.visible = false
		canal_waters.append(w_inst)

	# Batı Çalışma Alanı -> Ana Kanal su kolu
	for seg_x in range(11):
		var cx := -21.5 + float(seg_x) * 1.95
		var cy2 := sample_height(cx, 1.0, theme_id)
		var wall_x := BoxMesh.new()
		wall_x.size = Vector3(1.98, 0.22, 0.22)
		CharacterMeshBuilder._add_mesh(canal_root, wall_x, mat_stone, Vector3(cx, cy2 + 0.10, 0.22))
		CharacterMeshBuilder._add_mesh(canal_root, wall_x, mat_stone, Vector3(cx, cy2 + 0.10, 1.78))
		var bed2 := BoxMesh.new()
		bed2.size = Vector3(1.98, 0.06, 1.36)
		CharacterMeshBuilder._add_mesh(canal_root, bed2, mat_bed, Vector3(cx, cy2 + 0.02, 1.0))
		var wm2 := BoxMesh.new()
		wm2.size = Vector3(1.98, 0.14, 1.34)
		var w_inst2 := CharacterMeshBuilder._add_mesh(canal_root, wm2, mat_water, Vector3(cx, cy2 + 0.07, 1.0))
		w_inst2.visible = false
		canal_waters.append(w_inst2)

	# Kuzeybatı Ahşap Bordürlü Gerçekçi Tarla Parselleri (-12.5, -21.5..-12.2)
	var crop_soil_meshes: Array[MeshInstance3D] = []
	var crop_stalk_meshes: Array[MeshInstance3D] = []
	var mat_dry_soil := RealisticShaders.get_fertile_soil_mat(Color(0.68, 0.56, 0.42), 0.55)
	var mat_stalk := RealisticShaders.get_cloth_mat(Color(0.76, 0.64, 0.34), 2.0)

	var farm_root := Node3D.new()
	farm_root.name = "TerracedFarmPlots"
	parent.add_child(farm_root)

	for row in range(4):
		var z_pos := -21.5 + float(row) * 2.95
		var py := sample_height(-12.5, z_pos, theme_id)
		var bed_box := BoxMesh.new()
		bed_box.size = Vector3(9.4, 0.16, 1.85)
		var plot_mi := CharacterMeshBuilder._add_mesh(farm_root, bed_box, mat_dry_soil, Vector3(-12.5, py + 0.07, z_pos))
		crop_soil_meshes.append(plot_mi)

		# Ahşap tarla kenar kalasları
		var border_long := BoxMesh.new()
		border_long.size = Vector3(9.55, 0.22, 0.12)
		CharacterMeshBuilder._add_mesh(farm_root, border_long, mat_wood, Vector3(-12.5, py + 0.10, z_pos - 0.94))
		CharacterMeshBuilder._add_mesh(farm_root, border_long, mat_wood, Vector3(-12.5, py + 0.10, z_pos + 0.94))

		for col_idx in range(9):
			var x_pos := -16.5 + float(col_idx) * 1.0
			var sy := sample_height(x_pos, z_pos, theme_id)
			for sub_z in [-0.42, 0.42]:
				var sheaf := CylinderMesh.new()
				sheaf.top_radius = 0.16
				sheaf.bottom_radius = 0.07
				sheaf.height = 0.46
				var stalk_mi := CharacterMeshBuilder._add_mesh(farm_root, sheaf, mat_stalk, Vector3(x_pos, sy + 0.34, z_pos + sub_z))
				crop_stalk_meshes.append(stalk_mi)

	return {
		"mat_stone": mat_stone,
		"mat_ground": mat_ground,
		"mat_fertile": mat_fertile,
		"mat_dry_soil": mat_dry_soil,
		"mat_water": mat_water,
		"canal_waters": canal_waters,
		"crop_soil_meshes": crop_soil_meshes,
		"crop_stalk_meshes": crop_stalk_meshes,
		"tree_canopies": tree_canopies
	}


# =============================================================================
# KESİNTİSİZ ŞERİT TAŞ YOLLAR (Üst üste binen yuvarlak diskler tamamen kaldırıldı)
# =============================================================================
static func _build_ribbon_road(parent: Node3D, points: Array[Vector3], half_width: float, theme_id: String, mat_cobble: Material) -> void:
	if points.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var left_pts: Array[Vector3] = []
	var right_pts: Array[Vector3] = []
	var dists: Array[float] = []
	var acc_d := 0.0

	for i in range(points.size()):
		var p := points[i]
		var dir: Vector3
		if i == 0:
			dir = (points[1] - points[0]).normalized()
		elif i == points.size() - 1:
			dir = (points[i] - points[i - 1]).normalized()
		else:
			dir = (points[i + 1] - points[i - 1]).normalized()
		if i > 0:
			acc_d += p.distance_to(points[i - 1])
		var side := Vector3(-dir.z, 0.0, dir.x).normalized() * half_width
		var lp := p - side
		var rp := p + side
		lp.y = sample_height(lp.x, lp.z, theme_id) + 0.032
		rp.y = sample_height(rp.x, rp.z, theme_id) + 0.032
		left_pts.append(lp)
		right_pts.append(rp)
		dists.append(acc_d)

	for i in range(points.size() - 1):
		var v_l0 := left_pts[i]
		var v_r0 := right_pts[i]
		var v_l1 := left_pts[i + 1]
		var v_r1 := right_pts[i + 1]
		var u0 := dists[i] * 0.25
		var u1 := dists[i + 1] * 0.25

		st.set_uv(Vector2(0.0, u0)); st.add_vertex(v_l0)
		st.set_uv(Vector2(1.0, u0)); st.add_vertex(v_r0)
		st.set_uv(Vector2(1.0, u1)); st.add_vertex(v_r1)

		st.set_uv(Vector2(0.0, u0)); st.add_vertex(v_l0)
		st.set_uv(Vector2(1.0, u1)); st.add_vertex(v_r1)
		st.set_uv(Vector2(0.0, u1)); st.add_vertex(v_l1)

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_cobble
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _build_spacious_village_paths(parent: Node3D, theme_id: String, mat_stone: Material, mat_cobble: Material) -> void:
	var path_root := Node3D.new()
	path_root.name = "VillagePaths"
	parent.add_child(path_root)

	# 1. Güney Konaklama -> Kuzey Merkez Sarnıç kesintisiz taş yol
	var ns_pts: Array[Vector3] = []
	for i in range(25):
		var pz := 23.0 - float(i) * 1.92
		var px := 1.2 + sin(float(i) * 0.26) * 0.75
		ns_pts.append(Vector3(px, 0.0, pz))
	_build_ribbon_road(path_root, ns_pts, 1.55, theme_id, mat_cobble)

	# 2. Batı Çalışma Alanı -> Doğu Toplumsal Meydan kesintisiz taş bulvar
	var ew_pts: Array[Vector3] = []
	for j in range(25):
		var px2 := -22.0 + float(j) * 1.90
		var pz2 := 3.8 + sin(float(j) * 0.24) * 0.65
		ew_pts.append(Vector3(px2, 0.0, pz2))
	_build_ribbon_road(path_root, ew_pts, 1.55, theme_id, mat_cobble)

	# 3. Merkezden Pazar Alanına bağlantı yolu
	var mkt_pts: Array[Vector3] = []
	for m in range(10):
		var t := float(m) / 9.0
		mkt_pts.append(Vector3(lerpf(1.4, 9.8, t), 0.0, lerpf(3.2, -9.2, t)))
	_build_ribbon_road(path_root, mkt_pts, 1.35, theme_id, mat_cobble)

	# Su kanalı üzerinde iki zarif taş kemer köprü ve korkulukları
	for bz in [3.8, -9.5]:
		var by := sample_height(-1.0, bz, theme_id)
		var deck := BoxMesh.new()
		deck.size = Vector3(3.4, 0.18, 3.0)
		CharacterMeshBuilder._add_mesh(path_root, deck, mat_cobble, Vector3(-1.0, by + 0.16, bz))
		for side_z in [-1.42, 1.42]:
			var curb := BoxMesh.new()
			curb.size = Vector3(3.45, 0.42, 0.22)
			CharacterMeshBuilder._add_mesh(path_root, curb, mat_stone, Vector3(-1.0, by + 0.36, bz + side_z))


# =============================================================================
# BÖLGE 1: KONAKLAMA MAHALLESİ VE FOTOGERÇEKÇİ DOKULU MİMARİ EVLER (0, +27.5)
# =============================================================================
static func _build_home_zone(parent: Node3D, theme_id: String, mat_stone: Material, mat_cobble: Material) -> void:
	var home_root := Node3D.new()
	home_root.name = "KonaklamaAlani"
	var hy := sample_height(0.0, 27.5, theme_id)
	home_root.position = Vector3(0.0, hy, 27.5)
	parent.add_child(home_root)

	var patio := CylinderMesh.new()
	patio.top_radius = 8.0
	patio.bottom_radius = 8.4
	patio.height = 0.10
	var p_mi := CharacterMeshBuilder._add_mesh(home_root, patio, mat_cobble, Vector3(0.0, 0.03, -0.6), Vector3.ZERO, Vector3(1.20, 1.0, 0.85))
	p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat_wood := RealisticShaders.get_wood_mat(Color(0.88, 0.80, 0.72), 0.58)
	var mat_plaster := RealisticShaders.get_plaster_mat(Color(0.96, 0.93, 0.87), 0.36)
	var mat_roof := RealisticShaders.get_roof_mat(Color(0.95, 0.88, 0.82), 0.48)

	# Alçak kuru taş bahçe duvarı ve ahşap korkuluklar
	for side in [-1.0, 1.0]:
		var low_wall := BoxMesh.new()
		low_wall.size = Vector3(0.38, 0.62, 5.8)
		CharacterMeshBuilder._add_mesh(home_root, low_wall, mat_stone, Vector3(side * 7.6, 0.31, -1.2))

	var house_body := StaticBody3D.new()
	house_body.position = Vector3(0.0, 0.0, 2.5)
	home_root.add_child(house_body)
	var h_col := CollisionShape3D.new()
	var h_shape := BoxShape3D.new()
	h_shape.size = Vector3(7.2, 3.8, 3.8)
	h_col.shape = h_shape
	h_col.position = Vector3(0.0, 1.9, 0.0)
	house_body.add_child(h_col)

	_build_themed_house_mesh(house_body, theme_id, mat_stone, mat_wood, mat_plaster, mat_roof)

	for nb_pos in [Vector3(-16.8, 0.0, 26.8), Vector3(17.0, 0.0, 27.2), Vector3(-24.2, 0.0, 18.5), Vector3(23.8, 0.0, 20.5)]:
		var nby := sample_height(nb_pos.x, nb_pos.z, theme_id)
		var nb_house := StaticBody3D.new()
		nb_house.position = Vector3(nb_pos.x, nby, nb_pos.z)
		nb_house.rotation_degrees.y = 22.0 if nb_pos.x < 0.0 else -24.0
		nb_house.scale = Vector3(0.88, 0.90, 0.88)
		parent.add_child(nb_house)
		var ncol := CollisionShape3D.new()
		var nsh := BoxShape3D.new()
		nsh.size = Vector3(6.2, 3.5, 3.6)
		ncol.shape = nsh
		ncol.position = Vector3(0.0, 1.75, 0.0)
		nb_house.add_child(ncol)
		_build_themed_house_mesh(nb_house, theme_id, mat_stone, mat_wood, mat_plaster, mat_roof)


static func _build_themed_house_mesh(house_body: Node3D, theme_id: String, mat_stone: Material, mat_wood: Material, mat_plaster: Material, mat_roof: Material) -> void:
	var mat_dark_wood := RealisticShaders.get_wood_mat(Color(0.56, 0.44, 0.34), 0.65)
	var mat_clay := RealisticShaders.get_roof_mat(Color(0.90, 0.74, 0.62), 0.85)

	# Taş temel subasmanı (tüm dönem evlerini zemine gerçekçi oturtur)
	var plinth := BoxMesh.new()
	plinth.size = Vector3(6.5, 0.48, 3.6)
	CharacterMeshBuilder._add_mesh(house_body, plinth, mat_stone, Vector3(0.0, 0.24, 0.0))

	# Taş baca
	var chimney := BoxMesh.new()
	chimney.size = Vector3(0.52, 1.45, 0.52)
	CharacterMeshBuilder._add_mesh(house_body, chimney, mat_stone, Vector3(-1.95, 3.35, 0.45))

	# Ana sıvalı/taş duvar gövdesi
	var wall_mat: Material = mat_stone if (theme_id == "hittite_palace" or theme_id == "urartian_quarry" or theme_id == "seljuk_caravanserai") else mat_plaster
	var walls := BoxMesh.new()
	walls.size = Vector3(6.2, 2.45, 3.3)
	CharacterMeshBuilder._add_mesh(house_body, walls, wall_mat, Vector3(0.0, 1.68, 0.0))

	# Köşe ahşap/taş hatıllar ve saçak kirişi
	for cx in [-3.08, 3.08]:
		for cz in [-1.62, 1.62]:
			var post := BoxMesh.new()
			post.size = Vector3(0.18, 2.50, 0.18)
			CharacterMeshBuilder._add_mesh(house_body, post, mat_dark_wood, Vector3(cx, 1.68, cz))

	var lintel_beam := BoxMesh.new()
	lintel_beam.size = Vector3(6.38, 0.16, 3.46)
	CharacterMeshBuilder._add_mesh(house_body, lintel_beam, mat_dark_wood, Vector3(0.0, 2.88, 0.0))

	# Gerçekçi ahşap kapı ve kepenkli pencereler
	var door_frame := BoxMesh.new()
	door_frame.size = Vector3(1.16, 1.95, 0.16)
	CharacterMeshBuilder._add_mesh(house_body, door_frame, mat_stone, Vector3(0.0, 1.38, -1.66))
	var door_leaf := BoxMesh.new()
	door_leaf.size = Vector3(0.92, 1.78, 0.18)
	CharacterMeshBuilder._add_mesh(house_body, door_leaf, mat_dark_wood, Vector3(0.0, 1.32, -1.68))

	for wx in [-1.92, 1.92]:
		var win_frame := BoxMesh.new()
		win_frame.size = Vector3(0.96, 0.96, 0.14)
		CharacterMeshBuilder._add_mesh(house_body, win_frame, mat_dark_wood, Vector3(wx, 1.72, -1.66))
		var win_recess := BoxMesh.new()
		win_recess.size = Vector3(0.72, 0.74, 0.16)
		CharacterMeshBuilder._add_mesh(house_body, win_recess, CharacterMeshBuilder.make_mat(Color(0.14, 0.12, 0.10), 0.55), Vector3(wx, 1.72, -1.67))

	# Çatı: Terrakota kiremitli kırma çatı veya döneme özgü taş kubbe/teras
	if theme_id == "seljuk_caravanserai" or theme_id == "ottoman_divan":
		var roof_o := PrismMesh.new()
		roof_o.size = Vector3(6.75, 0.98, 3.85)
		CharacterMeshBuilder._add_mesh(house_body, roof_o, mat_roof, Vector3(0.0, 3.44, 0.0))
	elif theme_id == "hittite_palace" or theme_id == "urartian_quarry":
		var parapet := BoxMesh.new()
		parapet.size = Vector3(6.55, 0.36, 3.65)
		CharacterMeshBuilder._add_mesh(house_body, parapet, mat_stone, Vector3(0.0, 3.10, 0.0))
	else:
		var roof_i := PrismMesh.new()
		roof_i.size = Vector3(6.75, 1.04, 3.85)
		CharacterMeshBuilder._add_mesh(house_body, roof_i, mat_roof, Vector3(0.0, 3.46, 0.0))

	# Ön sundurma ahşap pergolası ve kapı önü terrakota su küpleri
	var pergola := BoxMesh.new()
	pergola.size = Vector3(4.6, 0.10, 1.45)
	CharacterMeshBuilder._add_mesh(house_body, pergola, mat_wood, Vector3(0.0, 2.52, -2.32))
	for px in [-2.1, 2.1]:
		var p_post := CylinderMesh.new()
		p_post.top_radius = 0.07
		p_post.bottom_radius = 0.08
		p_post.height = 2.45
		CharacterMeshBuilder._add_mesh(house_body, p_post, mat_wood, Vector3(px, 1.24, -2.92))

	for ax in [-1.35, 1.45]:
		var amph := SphereMesh.new()
		amph.radius = 0.23
		amph.height = 0.62
		CharacterMeshBuilder._add_mesh(house_body, amph, mat_clay, Vector3(ax, 0.56, -2.05))


# =============================================================================
# BÖLGE 2: ÇALIŞMA VE ÜRETİM ALANI (-26.5, +3.0)
# =============================================================================
static func _build_work_zone(parent: Node3D, theme_id: String, mat_stone: Material, mat_cobble: Material, mat_fertile: Material, mat_water: Material) -> void:
	var work_root := Node3D.new()
	work_root.name = "CalismaAlani"
	var wy := sample_height(-26.5, 3.0, theme_id)
	work_root.position = Vector3(-26.5, wy, 3.0)
	parent.add_child(work_root)

	var pad := CylinderMesh.new()
	pad.top_radius = 8.4
	pad.bottom_radius = 8.9
	pad.height = 0.09
	var pad_mi := CharacterMeshBuilder._add_mesh(work_root, pad, mat_cobble, Vector3(2.2, 0.03, 1.5), Vector3.ZERO, Vector3(0.95, 1.0, 1.15))
	pad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat_wood := RealisticShaders.get_wood_mat(Color(0.88, 0.80, 0.72), 0.58)
	var mat_steel := RealisticShaders.get_metal_mat(Color(0.32, 0.35, 0.40), 0.38, 0.82)
	var mat_linen := RealisticShaders.get_cloth_mat(Color(0.92, 0.89, 0.82), 1.4)

	match theme_id:
		"ionian_coast", "coastal_desalination":
			var sea := BoxMesh.new()
			sea.size = Vector3(36.0, 0.45, 110.0)
			CharacterMeshBuilder._add_mesh(work_root, sea, mat_water, Vector3(-19.5, -0.32 - wy, -2.0))
			for pz in [-6.5, 5.5]:
				var pier := BoxMesh.new()
				pier.size = Vector3(11.5, 0.20, 2.4)
				CharacterMeshBuilder._add_mesh(work_root, pier, mat_wood, Vector3(-6.8, 0.46, pz))
				for pile_x in [-2.0, -5.5, -9.0, -12.0]:
					for pile_z in [-1.0, 1.0]:
						var p_leg := CylinderMesh.new()
						p_leg.top_radius = 0.11
						p_leg.bottom_radius = 0.13
						p_leg.height = 1.45
						CharacterMeshBuilder._add_mesh(work_root, p_leg, mat_wood, Vector3(pile_x, 0.0, pz + pile_z))
				# Ahşap balıkçı teknesi ve direği
				var boat_node := Node3D.new()
				boat_node.position = Vector3(-11.2, -0.02 - wy, pz + 2.5)
				boat_node.rotation_degrees.y = 14.0
				work_root.add_child(boat_node)
				var hull := SphereMesh.new()
				hull.radius = 1.35
				hull.height = 1.05
				CharacterMeshBuilder._add_mesh(boat_node, hull, mat_wood, Vector3.ZERO, Vector3.ZERO, Vector3(2.35, 0.52, 0.82))
				var mast := CylinderMesh.new()
				mast.top_radius = 0.05
				mast.bottom_radius = 0.07
				mast.height = 2.9
				CharacterMeshBuilder._add_mesh(boat_node, mast, mat_wood, Vector3(0.15, 1.45, 0.0))
				var sail := BoxMesh.new()
				sail.size = Vector3(0.06, 1.45, 1.85)
				CharacterMeshBuilder._add_mesh(boat_node, sail, mat_linen, Vector3(0.20, 1.85, 0.0), Vector3(0.0, 16.0, 0.0))

		"urartian_quarry":
			var mat_basalt := RealisticShaders.get_stone_mat(Color(0.55, 0.52, 0.48), 0.35)
			for i in range(6):
				var rock_m := SphereMesh.new()
				rock_m.radius = 3.5
				rock_m.height = 5.4 + float(i % 2) * 1.8
				CharacterMeshBuilder._add_mesh(work_root, rock_m, mat_basalt, Vector3(-10.5, 2.0, -12.0 + float(i) * 5.2), Vector3.ZERO, Vector3(1.15, 1.0, 1.2))
				if i < 5:
					var arch_p := BoxMesh.new()
					arch_p.size = Vector3(1.25, 4.2, 1.25)
					CharacterMeshBuilder._add_mesh(work_root, arch_p, mat_stone, Vector3(-5.8, 2.1, -10.0 + float(i) * 5.2))
			var duct := BoxMesh.new()
			duct.size = Vector3(1.6, 0.9, 25.0)
			CharacterMeshBuilder._add_mesh(work_root, duct, mat_stone, Vector3(-5.8, 4.5, 0.4))

		"hittite_palace":
			var palace_podium := BoxMesh.new()
			palace_podium.size = Vector3(7.5, 1.2, 20.0)
			CharacterMeshBuilder._add_mesh(work_root, palace_podium, mat_stone, Vector3(-9.2, 0.6, 0.0))
			var palace_hall := BoxMesh.new()
			palace_hall.size = Vector3(5.6, 4.2, 17.0)
			CharacterMeshBuilder._add_mesh(work_root, palace_hall, mat_stone, Vector3(-9.8, 3.2, 0.0))
			for cz in [-6.0, -2.0, 2.0, 6.0]:
				var p_col := CylinderMesh.new()
				p_col.top_radius = 0.32
				p_col.bottom_radius = 0.38
				p_col.height = 3.9
				CharacterMeshBuilder._add_mesh(work_root, p_col, mat_wood, Vector3(-6.4, 3.1, cz))

		"andalusian_noria":
			var river := BoxMesh.new()
			river.size = Vector3(6.2, 0.22, 38.0)
			CharacterMeshBuilder._add_mesh(work_root, river, mat_water, Vector3(-8.5, 0.04, 0.0))
			for wz in [-7.0, 7.0]:
				var big_wheel := TorusMesh.new()
				big_wheel.inner_radius = 2.6
				big_wheel.outer_radius = 2.95
				CharacterMeshBuilder._add_mesh(work_root, big_wheel, mat_wood, Vector3(-6.8, 3.0, wz), Vector3(0.0, 90.0, 0.0))

		"rail_station_1877":
			for rx in [-8.2, -6.8]:
				var rail := BoxMesh.new()
				rail.size = Vector3(0.16, 0.16, 44.0)
				CharacterMeshBuilder._add_mesh(work_root, rail, mat_steel, Vector3(rx, 0.12, 0.0))
			var loco_boiler := CapsuleMesh.new()
			loco_boiler.radius = 0.86
			loco_boiler.height = 5.2
			CharacterMeshBuilder._add_mesh(work_root, loco_boiler, mat_steel, Vector3(-7.5, 1.55, -3.6), Vector3(90.0, 0.0, 0.0))

		_:
			var mason_hall := BoxMesh.new()
			mason_hall.size = Vector3(6.2, 3.4, 14.5)
			CharacterMeshBuilder._add_mesh(work_root, mason_hall, mat_stone, Vector3(-9.0, 1.7, 0.0))
			var roof_w := PrismMesh.new()
			roof_w.size = Vector3(6.6, 1.1, 15.0)
			CharacterMeshBuilder._add_mesh(work_root, roof_w, RealisticShaders.get_roof_mat(), Vector3(-9.0, 3.95, 0.0))


# =============================================================================
# BÖLGE 3: FOTOGERÇEKÇİ DOKUMA TENTELİ PAZAR VE TİCARET MEYDANI (+10.5, -10.5)
# =============================================================================
static func _build_marketplace_zone(parent: Node3D, theme_id: String, mat_stone: Material, mat_cobble: Material) -> void:
	var market_root := Node3D.new()
	market_root.name = "PazarAlani"
	var my := sample_height(10.5, -10.5, theme_id)
	market_root.position = Vector3(10.5, my, -10.5)
	parent.add_child(market_root)

	var bazaar_floor := CylinderMesh.new()
	bazaar_floor.top_radius = 8.8
	bazaar_floor.bottom_radius = 9.2
	bazaar_floor.height = 0.10
	var bf_mi := CharacterMeshBuilder._add_mesh(market_root, bazaar_floor, mat_cobble, Vector3(0.0, 0.03, 0.0))
	bf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat_wood := RealisticShaders.get_wood_mat(Color(0.88, 0.82, 0.74), 0.58)
	var mat_canopy_rust := RealisticShaders.get_awning_mat(Color(0.98, 0.94, 0.88), 0.65)
	var mat_canopy_olive := RealisticShaders.get_awning_mat(Color(0.84, 0.90, 0.80), 0.65)
	var mat_clay := RealisticShaders.get_roof_mat(Color(0.90, 0.76, 0.64), 0.85)
	var mat_burlap := RealisticShaders.get_cloth_mat(Color(0.80, 0.70, 0.54), 1.40)

	var neighbor_stalls := [
		{"pos": Vector3(4.4, 0.0, -3.4), "rot": -28.0, "mat": mat_canopy_olive},
		{"pos": Vector3(4.7, 0.0, 3.5), "rot": -152.0, "mat": mat_canopy_rust},
		{"pos": Vector3(-4.6, 0.0, -4.1), "rot": 24.0, "mat": mat_canopy_rust}
	]
	for ns in neighbor_stalls:
		var st_node := Node3D.new()
		st_node.position = ns["pos"]
		st_node.rotation_degrees.y = float(ns["rot"])
		market_root.add_child(st_node)

		var tbl_top := BoxMesh.new()
		tbl_top.size = Vector3(2.7, 0.12, 1.35)
		CharacterMeshBuilder._add_mesh(st_node, tbl_top, mat_wood, Vector3(0.0, 0.84, 0.0))
		var tbl_base := BoxMesh.new()
		tbl_base.size = Vector3(2.5, 0.78, 1.20)
		CharacterMeshBuilder._add_mesh(st_node, tbl_base, mat_wood, Vector3(0.0, 0.39, 0.0))

		var top_c := BoxMesh.new()
		top_c.size = Vector3(3.0, 0.07, 1.85)
		CharacterMeshBuilder._add_mesh(st_node, top_c, ns["mat"], Vector3(0.0, 2.32, 0.04), Vector3(8.0, 0.0, 0.0))
		for sx in [-1.22, 1.22]:
			for sz in [-0.52, 0.52]:
				var pole := CylinderMesh.new()
				pole.top_radius = 0.055
				pole.bottom_radius = 0.065
				pole.height = 2.30
				CharacterMeshBuilder._add_mesh(st_node, pole, mat_wood, Vector3(sx, 1.15, sz))

		# Tezgâh üstü gerçekçi çuvallar, ahşap sandıklar ve amforalar (turuncu plastik toplar yerine!)
		var crate := BoxMesh.new()
		crate.size = Vector3(0.56, 0.32, 0.46)
		CharacterMeshBuilder._add_mesh(st_node, crate, mat_wood, Vector3(-0.68, 1.05, 0.0))
		var sack_m := SphereMesh.new()
		sack_m.radius = 0.25
		sack_m.height = 0.42
		CharacterMeshBuilder._add_mesh(st_node, sack_m, mat_burlap, Vector3(0.0, 1.04, 0.05), Vector3.ZERO, Vector3(1.15, 0.85, 0.95))
		var amph_m := SphereMesh.new()
		amph_m.radius = 0.20
		amph_m.height = 0.54
		CharacterMeshBuilder._add_mesh(st_node, amph_m, mat_clay, Vector3(0.68, 1.12, -0.05))

	# Pazar ortası taş sütunlu bronz meşale/fener
	var m_col := CylinderMesh.new()
	m_col.top_radius = 0.16
	m_col.bottom_radius = 0.22
	m_col.height = 2.4
	CharacterMeshBuilder._add_mesh(market_root, m_col, mat_stone, Vector3(0.8, 1.2, 0.2))
	var brazier := CylinderMesh.new()
	brazier.top_radius = 0.28
	brazier.bottom_radius = 0.16
	brazier.height = 0.24
	CharacterMeshBuilder._add_mesh(market_root, brazier, RealisticShaders.get_metal_mat(Color(0.55, 0.40, 0.22), 0.42, 0.80), Vector3(0.8, 2.50, 0.2))


# =============================================================================
# BÖLGE 4: TOPLUMSAL MEYDAN VE ANITSAL TAPINAK / KÜLLİYE (+26.5, +4.0)
# =============================================================================
static func _build_social_zone(parent: Node3D, era_id: String, theme_id: String, mat_stone: Material, mat_cobble: Material) -> void:
	var social_root := Node3D.new()
	social_root.name = "ToplumsalAlan"
	var sy := sample_height(26.5, 4.0, theme_id)
	social_root.position = Vector3(26.5, sy, 4.0)
	parent.add_child(social_root)

	var square := CylinderMesh.new()
	square.top_radius = 11.2
	square.bottom_radius = 11.6
	square.height = 0.10
	var sq_mi := CharacterMeshBuilder._add_mesh(social_root, square, mat_cobble, Vector3(-0.5, 0.03, 0.0), Vector3.ZERO, Vector3(0.96, 1.0, 1.12))
	sq_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var well_ring := TorusMesh.new()
	well_ring.inner_radius = 0.88
	well_ring.outer_radius = 1.20
	CharacterMeshBuilder._add_mesh(social_root, well_ring, mat_stone, Vector3(-1.5, 0.42, 0.0), Vector3.ZERO, Vector3(1.0, 2.2, 1.0))

	for bz in [-4.8, 4.8]:
		var bench := BoxMesh.new()
		bench.size = Vector3(3.2, 0.46, 0.62)
		CharacterMeshBuilder._add_mesh(social_root, bench, mat_stone, Vector3(-1.5, 0.23, bz))

	var sanct_body := StaticBody3D.new()
	sanct_body.position = Vector3(7.8, 0.0, -4.2)
	social_root.add_child(sanct_body)
	var s_col := CollisionShape3D.new()
	var s_box := BoxShape3D.new()
	s_box.size = Vector3(4.8, 5.6, 9.8)
	s_col.shape = s_box
	s_col.position = Vector3(0.0, 2.8, 0.0)
	sanct_body.add_child(s_col)

	var mat_roof := RealisticShaders.get_roof_mat()
	var mat_plaster := RealisticShaders.get_plaster_mat()

	var podium := BoxMesh.new()
	podium.size = Vector3(4.6, 0.95, 9.6)
	CharacterMeshBuilder._add_mesh(sanct_body, podium, mat_stone, Vector3(0.0, 0.48, 0.0))

	if era_id == "era_1_antiquity":
		var cella := BoxMesh.new()
		cella.size = Vector3(2.8, 3.6, 7.6)
		CharacterMeshBuilder._add_mesh(sanct_body, cella, mat_plaster, Vector3(0.6, 2.75, 0.0))
		for cz in [-3.6, -1.2, 1.2, 3.6]:
			var t_col := CylinderMesh.new()
			t_col.top_radius = 0.32
			t_col.bottom_radius = 0.40
			t_col.height = 3.7
			CharacterMeshBuilder._add_mesh(sanct_body, t_col, mat_stone, Vector3(-1.5, 2.8, cz))
		var entablature := BoxMesh.new()
		entablature.size = Vector3(4.5, 0.45, 9.5)
		CharacterMeshBuilder._add_mesh(sanct_body, entablature, mat_stone, Vector3(0.0, 4.85, 0.0))
		var pediment := PrismMesh.new()
		pediment.size = Vector3(9.6, 1.35, 4.6)
		CharacterMeshBuilder._add_mesh(sanct_body, pediment, mat_roof, Vector3(0.0, 5.72, 0.0), Vector3(0.0, 90.0, 0.0))
	else:
		var hall_b := BoxMesh.new()
		hall_b.size = Vector3(4.2, 3.6, 9.0)
		CharacterMeshBuilder._add_mesh(sanct_body, hall_b, mat_stone, Vector3(0.0, 2.75, 0.0))
		var dome_m := SphereMesh.new()
		dome_m.radius = 2.4
		dome_m.height = 2.5
		CharacterMeshBuilder._add_mesh(sanct_body, dome_m, mat_roof, Vector3(0.0, 4.8, 0.0))


# =============================================================================
# DOĞAL AKDENİZ ZEYTİN, ÇINAR VE SELVİ AĞAÇLARI + YUMUŞAK BİTKİ KÜMELERİ
# =============================================================================
static func _populate_spacious_landscape(parent: Node3D, _era_id: String, theme_id: String, mat_stone: Material) -> Array[MeshInstance3D]:
	var details_root := Node3D.new()
	details_root.name = "LivingVillageDetails"
	parent.add_child(details_root)

	var mat_trunk := RealisticShaders.get_bark_mat(Color(0.88, 0.82, 0.75), 0.90)
	var mat_foliage := RealisticShaders.get_foliage_mat(Color(0.90, 0.94, 0.84), 0.72)
	var mat_cypress := RealisticShaders.get_foliage_mat(Color(0.68, 0.78, 0.64), 0.85)
	var mat_shrub := RealisticShaders.get_foliage_mat(Color(0.84, 0.88, 0.72), 0.95)
	var mat_wood := RealisticShaders.get_wood_mat(Color(0.88, 0.80, 0.72), 0.60)

	var canopies: Array[MeshInstance3D] = []
	var is_coastal := (theme_id == "ionian_coast" or theme_id == "coastal_desalination")

	var tree_spots := [
		{"pos": Vector3(27.5, 0.0, 13.5), "scale": 1.55},
		{"pos": Vector3(17.8, 0.0, -14.8), "scale": 1.30},
		{"pos": Vector3(-10.5, 0.0, 18.8), "scale": 1.25},
		{"pos": Vector3(11.5, 0.0, 18.5), "scale": 1.20},
		{"pos": Vector3(-8.0, 0.0, -29.5), "scale": 1.32},
		{"pos": Vector3(14.8, 0.0, -27.5), "scale": 1.25},
		{"pos": Vector3(34.5, 0.0, 15.5), "scale": 1.42},
		{"pos": Vector3(-21.5, 0.0, -16.5), "scale": 1.22},
		{"pos": Vector3(-14.5, 0.0, 10.2), "scale": 1.15},
		{"pos": Vector3(15.6, 0.0, 8.2), "scale": 1.18}
	]

	for ts in tree_spots:
		var tp: Vector3 = ts["pos"]
		if is_coastal and tp.x < -25.0:
			continue
		var ty := sample_height(tp.x, tp.z, theme_id)
		var sc := float(ts["scale"])
		var t_node := Node3D.new()
		t_node.position = Vector3(tp.x, ty, tp.z)
		t_node.scale = Vector3.ONE * sc
		details_root.add_child(t_node)

		# Boğumlu gerçekçi zeytin/çınar gövdesi ve yan dallar
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.19
		trunk.bottom_radius = 0.31
		trunk.height = 1.95
		CharacterMeshBuilder._add_mesh(t_node, trunk, mat_trunk, Vector3(0.0, 0.95, 0.0), Vector3(3.0, 0.0, -2.0))

		for b_cfg in [
			{"pos": Vector3(-0.34, 1.95, 0.16), "rot": Vector3(12.0, 0.0, 28.0)},
			{"pos": Vector3(0.36, 1.98, -0.14), "rot": Vector3(-10.0, 0.0, -26.0)},
			{"pos": Vector3(0.08, 2.02, 0.32), "rot": Vector3(24.0, 0.0, -6.0)}
		]:
			var limb := CylinderMesh.new()
			limb.top_radius = 0.09
			limb.bottom_radius = 0.15
			limb.height = 0.95
			CharacterMeshBuilder._add_mesh(t_node, limb, mat_trunk, b_cfg["pos"], b_cfg["rot"])

		# Katmanlı, gerçek yaprak dokulu Akdeniz ağacı tacı
		for leaf_cfg in [
			{"pos": Vector3(0.0, 2.82, 0.0), "scl": Vector3(1.35, 0.82, 1.32)},
			{"pos": Vector3(-0.78, 2.48, 0.36), "scl": Vector3(1.05, 0.72, 1.02)},
			{"pos": Vector3(0.80, 2.50, -0.32), "scl": Vector3(1.08, 0.74, 1.0)},
			{"pos": Vector3(0.18, 2.54, 0.76), "scl": Vector3(0.98, 0.70, 0.96)},
			{"pos": Vector3(-0.22, 2.52, -0.72), "scl": Vector3(0.96, 0.68, 0.94)}
		]:
			var crown := SphereMesh.new()
			crown.radius = 0.95
			crown.height = 1.65
			var c_mi := CharacterMeshBuilder._add_mesh(t_node, crown, mat_foliage, leaf_cfg["pos"], Vector3.ZERO, leaf_cfg["scl"])
			canopies.append(c_mi)

		# Ağaç dibi doğal Akdeniz maki çalısı
		var bush := SphereMesh.new()
		bush.radius = 0.58
		bush.height = 0.68
		CharacterMeshBuilder._add_mesh(t_node, bush, mat_shrub, Vector3(0.65, 0.22, 0.45), Vector3.ZERO, Vector3(1.2, 0.75, 1.1))

	# Katmanlı Akdeniz Selvi Ağaçları
	for cyp_pos in [Vector3(-4.8, 0.0, 14.5), Vector3(6.8, 0.0, 14.5), Vector3(4.2, 0.0, -3.5), Vector3(20.5, 0.0, -8.5), Vector3(-6.0, 0.0, -8.0)]:
		var cy := sample_height(cyp_pos.x, cyp_pos.z, theme_id)
		var tr := CylinderMesh.new()
		tr.top_radius = 0.11
		tr.bottom_radius = 0.16
		tr.height = 1.2
		CharacterMeshBuilder._add_mesh(details_root, tr, mat_trunk, Vector3(cyp_pos.x, cy + 0.60, cyp_pos.z))
		for tier in range(3):
			var c_rad := 0.58 - float(tier) * 0.13
			var c_h := 1.85 - float(tier) * 0.22
			var cone_c := CylinderMesh.new()
			cone_c.top_radius = c_rad * 0.35
			cone_c.bottom_radius = c_rad
			cone_c.height = c_h
			CharacterMeshBuilder._add_mesh(details_root, cone_c, mat_cypress, Vector3(cyp_pos.x, cy + 1.55 + float(tier) * 1.05, cyp_pos.z))

	# Doğal kireçtaşı kayalar ve yanlarında yumuşak maki çalıları (siyah sivri üçgen dikenler YOK!)
	var boulder_spots := [
		Vector3(-15.5, 0.0, -4.5), Vector3(6.5, 0.0, -21.5), Vector3(-24.5, 0.0, 22.5),
		Vector3(28.5, 0.0, 22.5), Vector3(-5.5, 0.0, -32.5), Vector3(33.5, 0.0, -12.5),
		Vector3(-18.5, 0.0, 14.5), Vector3(19.5, 0.0, -22.5), Vector3(-3.5, 0.0, 9.5)
	]
	for bp in boulder_spots:
		if is_coastal and bp.x < -25.0:
			continue
		var by := sample_height(bp.x, bp.z, theme_id)
		var rock := SphereMesh.new()
		rock.radius = 0.82
		rock.height = 1.08
		CharacterMeshBuilder._add_mesh(details_root, rock, mat_stone, Vector3(bp.x, by + 0.26, bp.z), Vector3(10.0, 25.0, 6.0), Vector3(1.35, 0.68, 1.08))
		var low_bush := SphereMesh.new()
		low_bush.radius = 0.52
		low_bush.height = 0.56
		CharacterMeshBuilder._add_mesh(details_root, low_bush, mat_shrub, Vector3(bp.x + 0.85, by + 0.18, bp.z + 0.35), Vector3.ZERO, Vector3(1.15, 0.72, 1.05))

	# Pazar girişinde gerçekçi ahşap yük arabası ve çuvallar
	var cart_y := sample_height(4.8, -5.8, theme_id)
	var cart := Node3D.new()
	cart.position = Vector3(4.8, cart_y, -5.8)
	cart.rotation_degrees.y = -32.0
	details_root.add_child(cart)
	var cart_bed := BoxMesh.new()
	cart_bed.size = Vector3(1.45, 0.38, 2.05)
	CharacterMeshBuilder._add_mesh(cart, cart_bed, mat_wood, Vector3(0.0, 0.58, 0.0))
	for wx in [-0.78, 0.78]:
		var wh := TorusMesh.new()
		wh.inner_radius = 0.36
		wh.outer_radius = 0.46
		CharacterMeshBuilder._add_mesh(cart, wh, mat_wood, Vector3(wx, 0.46, 0.0), Vector3(0.0, 0.0, 90.0))

	return canopies


static func apply_irrigation_level(world_refs: Dictionary, ratio: float) -> void:
	var clamped_r := clampf(ratio, 0.0, 1.0)
	var mat_g := world_refs.get("mat_ground") as ShaderMaterial
	if mat_g:
		mat_g.set_shader_parameter("irrigation_level", clamped_r)

	var canal_waters: Array = world_refs.get("canal_waters", [])
	for cw in canal_waters:
		var mi := cw as MeshInstance3D
		if mi:
			mi.visible = clamped_r > 0.15

	var soil_meshes: Array = world_refs.get("crop_soil_meshes", [])
	var mat_fertile: Material = world_refs.get("mat_fertile")
	var mat_dry_soil: Material = world_refs.get("mat_dry_soil")
	for sm in soil_meshes:
		var mi := sm as MeshInstance3D
		if mi:
			mi.material_override = mat_fertile if clamped_r >= 0.30 else mat_dry_soil

	var stalk_meshes: Array = world_refs.get("crop_stalk_meshes", [])
	var stalk_col := Color(0.76, 0.64, 0.34).lerp(Color(0.46, 0.72, 0.34), clamped_r)
	var mat_stalk := RealisticShaders.get_cloth_mat(stalk_col, 2.0)
	var stalk_scale_y := lerpf(0.85, 1.65, clamped_r)
	for stm in stalk_meshes:
		var mi := stm as MeshInstance3D
		if mi:
			mi.material_override = mat_stalk
			mi.scale = Vector3(1.0, stalk_scale_y, 1.0)

	var canopies: Array = world_refs.get("tree_canopies", [])
	var leaf_col := Color(0.88, 0.92, 0.80).lerp(Color(0.76, 0.98, 0.76), clamped_r)
	var mat_leaf := RealisticShaders.get_foliage_mat(leaf_col, 0.72)
	for cm in canopies:
		var mi := cm as MeshInstance3D
		if mi:
			mi.material_override = mat_leaf
