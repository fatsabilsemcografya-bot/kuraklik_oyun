class_name WorldBuilder3D
extends RefCounted

const RealisticShaders = preload("res://scripts/RealisticShaders.gd")
const CityArchitect3D = preload("res://scripts/CityArchitect3D.gd")

## 12 Karaktere Özel Devasa (320x320m) Şehir, Farklı Bölge Planları, Surlar, Su Kemerleri ve Büyük Bulvarlar Kurucusu


static func sample_height(x: float, z: float, theme_id: String) -> float:
	var is_coastal := (theme_id == "ionian_coast" or theme_id == "coastal_desalination")
	var has_river := (theme_id == "andalusian_noria" or theme_id == "modern_dam")

	# Geniş kıyı haritalarında batı açık denizi (-58m ötesi)
	if is_coastal and x < -58.0:
		var sea_t := clampf((-58.0 - x) / 18.0, 0.0, 1.8)
		return -sea_t * 0.95 + sin(z * 0.10) * 0.05

	# Nehir şehirlerinde (Kurtuba / Baraj Havzası) merkez nehir yatağı (-2m Z hattı)
	if has_river and absf(z + 2.0) < 7.2:
		var riv_t := 1.0 - (absf(z + 2.0) / 7.2)
		return -smoothstep(0.0, 1.0, riv_t) * 0.65

	# Geniş metropol tabanı: rahat yürünür yumuşak topoğrafya
	var h := sin(x * 0.042) * cos(z * 0.042) * 0.28 + sin((x + z) * 0.028) * 0.16

	# Çevre ufuk dağları şehri daraltmamak için 112m ötesinde yükselir (312x312m dev havza!)
	var radial := maxf(absf(x), absf(z))
	if radial > 112.0:
		var rim_t := (radial - 112.0) / 42.0
		h += rim_t * rim_t * 11.5 + sin(x * 0.11) * cos(z * 0.10) * 0.95

	return h


static func _build_smooth_terrain_mesh(theme_id: String, mat_ground: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	body.input_ray_pickable = true

	var grid_n := 64
	var half_ext := 156.0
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

			var uv00 := Vector2((x0 + half_ext) * 0.08, (z0 + half_ext) * 0.08)
			var uv10 := Vector2((x1 + half_ext) * 0.08, (z0 + half_ext) * 0.08)
			var uv01 := Vector2((x0 + half_ext) * 0.08, (z1 + half_ext) * 0.08)
			var uv11 := Vector2((x1 + half_ext) * 0.08, (z1 + half_ext) * 0.08)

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
	var layout := CityArchitect3D.get_city_layout(theme_id)
	var is_coastal: bool = bool(layout.get("coastal", false))

	var ground_tint: Color = wp.get("ground_tint", Color(0.90, 0.85, 0.76))

	var mat_ground := RealisticShaders.create_terrain_material(ground_tint, is_coastal)
	var mat_stone := RealisticShaders.get_stone_mat(Color(0.92, 0.89, 0.83), 0.42)
	var mat_cobble := RealisticShaders.get_cobble_mat(Color(0.93, 0.90, 0.84), 0.34, true)
	var mat_fertile := RealisticShaders.get_fertile_soil_mat(Color(0.74, 0.66, 0.54), 0.48)
	var mat_water := RealisticShaders.create_water_material(Color(0.05, 0.25, 0.38), Color(0.13, 0.48, 0.58))
	var mat_wood := RealisticShaders.get_wood_mat(Color(0.90, 0.84, 0.76), 0.58)

	# 1. DEVASA 312x312m ARAZİ
	var floor_body := _build_smooth_terrain_mesh(theme_id, mat_ground)
	parent.add_child(floor_body)

	# 2. KARAKTERE ÖZGÜ METROPOL PLANI: SURLAR, SU KEMERLERİ, NEHİR, SİMGE ANITLAR VE 48+ MAHALLE BİNASI
	CityArchitect3D.build_unique_metropolis(parent, theme_id, layout, mat_stone, mat_cobble, mat_water)

	# 3. DİNAMİK ŞEHİR BULVARLARI VE BÖLGE BAĞLANTI CADDE AĞI
	_build_city_boulevards(parent, theme_id, layout, mat_cobble)

	# 4. KONAKLAMA MAHALLESİ (Karaktere Özgü Konumda!)
	_build_home_zone(parent, theme_id, layout["home"], mat_stone, mat_cobble)

	# 5. ÇALIŞMA VE MÜHENDİSLİK SAHASI (Karaktere Özgü Konumda!)
	_build_work_zone(parent, theme_id, layout["work"], mat_stone, mat_cobble, mat_fertile, mat_water)

	# 6. BÜYÜK PAZAR VE BEDESTEN MEYDANI (Karaktere Özgü Konumda!)
	_build_marketplace_zone(parent, theme_id, layout["market"], mat_stone, mat_cobble)

	# 7. TOPLUMSAL MEYDAN VE ANITSAL YAPI (Karaktere Özgü Konumda!)
	_build_social_zone(parent, era_id, theme_id, layout["social"], mat_stone, mat_cobble)

	# 8. KORULAR, PARKLAR VE AĞAÇLI BULVARLAR
	var tree_canopies := _populate_city_parks_and_groves(parent, theme_id, layout, mat_stone, mat_wood)

	# 9. BÜYÜK SULAMA KANALLARI VE TERASLI TARIM BÖLGESİ (layout["basin"] -> layout["farm"])
	var canal_root := Node3D.new()
	canal_root.name = "IrrigationCanals"
	parent.add_child(canal_root)

	var canal_waters: Array[MeshInstance3D] = []
	var mat_bed := RealisticShaders.get_stone_mat(Color(0.54, 0.50, 0.45), 0.60)
	var basin_p: Vector3 = layout["basin"]
	var farm_p: Vector3 = layout["farm"]

	var c_steps := 18
	for seg in range(c_steps):
		var t0 := float(seg) / float(c_steps)
		var t1 := float(seg + 1) / float(c_steps)
		var p_mid := basin_p.lerp(farm_p, (t0 + t1) * 0.5)
		var seg_len := basin_p.distance_to(farm_p) / float(c_steps)
		var yaw := atan2(farm_p.x - basin_p.x, farm_p.z - basin_p.z)
		var cy := sample_height(p_mid.x, p_mid.z, theme_id)

		var seg_node := Node3D.new()
		seg_node.position = Vector3(p_mid.x, cy, p_mid.z)
		seg_node.rotation.y = yaw
		canal_root.add_child(seg_node)

		var wall_b := BoxMesh.new()
		wall_b.size = Vector3(0.24, 0.26, seg_len + 0.1)
		CharacterMeshBuilder._add_mesh(seg_node, wall_b, mat_stone, Vector3(-0.92, 0.12, 0.0))
		CharacterMeshBuilder._add_mesh(seg_node, wall_b, mat_stone, Vector3(0.92, 0.12, 0.0))
		var bed := BoxMesh.new()
		bed.size = Vector3(1.64, 0.06, seg_len + 0.1)
		CharacterMeshBuilder._add_mesh(seg_node, bed, mat_bed, Vector3(0.0, 0.02, 0.0))
		var wm := BoxMesh.new()
		wm.size = Vector3(1.60, 0.15, seg_len + 0.1)
		var w_inst := CharacterMeshBuilder._add_mesh(seg_node, wm, mat_water, Vector3(0.0, 0.08, 0.0))
		w_inst.visible = false
		canal_waters.append(w_inst)

	# Büyük Teraslı Tarım Kuşağı (6 Geniş Parsel!)
	var crop_soil_meshes: Array[MeshInstance3D] = []
	var crop_stalk_meshes: Array[MeshInstance3D] = []
	var mat_dry_soil := RealisticShaders.get_fertile_soil_mat(Color(0.68, 0.56, 0.42), 0.55)
	var mat_stalk := RealisticShaders.get_cloth_mat(Color(0.76, 0.64, 0.34), 2.0)

	var farm_root := Node3D.new()
	farm_root.name = "TerracedFarmPlots"
	parent.add_child(farm_root)

	for row in range(6):
		var z_pos := farm_p.z - 6.5 + float(row) * 2.85
		var fx := farm_p.x
		var py := sample_height(fx, z_pos, theme_id)
		var bed_box := BoxMesh.new()
		bed_box.size = Vector3(12.4, 0.16, 1.90)
		var plot_mi := CharacterMeshBuilder._add_mesh(farm_root, bed_box, mat_dry_soil, Vector3(fx, py + 0.07, z_pos))
		crop_soil_meshes.append(plot_mi)

		var border_long := BoxMesh.new()
		border_long.size = Vector3(12.55, 0.22, 0.12)
		CharacterMeshBuilder._add_mesh(farm_root, border_long, mat_wood, Vector3(fx, py + 0.10, z_pos - 0.96))
		CharacterMeshBuilder._add_mesh(farm_root, border_long, mat_wood, Vector3(fx, py + 0.10, z_pos + 0.96))

		for col_idx in range(11):
			var x_pos := fx - 5.2 + float(col_idx) * 1.04
			var sy := sample_height(x_pos, z_pos, theme_id)
			for sub_z in [-0.44, 0.44]:
				var sheaf := CylinderMesh.new()
				sheaf.top_radius = 0.17
				sheaf.bottom_radius = 0.07
				sheaf.height = 0.48
				var stalk_mi := CharacterMeshBuilder._add_mesh(farm_root, sheaf, mat_stalk, Vector3(x_pos, sy + 0.34, z_pos + sub_z))
				crop_stalk_meshes.append(stalk_mi)

	return {
		"layout": layout,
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
# GENİŞ ŞEHİR BULVARLARI VE CADDE AĞI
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
		lp.y = sample_height(lp.x, lp.z, theme_id) + 0.035
		rp.y = sample_height(rp.x, rp.z, theme_id) + 0.035
		left_pts.append(lp)
		right_pts.append(rp)
		dists.append(acc_d)

	for i in range(points.size() - 1):
		var v_l0 := left_pts[i]
		var v_r0 := right_pts[i]
		var v_l1 := left_pts[i + 1]
		var v_r1 := right_pts[i + 1]
		var u0 := dists[i] * 0.22
		var u1 := dists[i + 1] * 0.22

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


static func _make_road_points(from_p: Vector3, to_p: Vector3, segs: int = 18, curve_amp: float = 1.6) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var dir := (to_p - from_p).normalized()
	var perp := Vector3(-dir.z, 0.0, dir.x)
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var base := from_p.lerp(to_p, t)
		base += perp * sin(t * PI) * curve_amp
		base.y = 0.0
		pts.append(base)
	return pts


static func _build_city_boulevards(parent: Node3D, theme_id: String, layout: Dictionary, mat_cobble: Material) -> void:
	var path_root := Node3D.new()
	path_root.name = "CityBoulevards"
	parent.add_child(path_root)

	var is_coastal: bool = bool(layout.get("coastal", false))
	var hub := Vector3(0.0, 0.0, 0.0)

	# 1. Kuzey-Güney ve Doğu-Batı Ana İmparatorluk / Kent Bulvarları (Şehir Kapılarına Kadar!)
	_build_ribbon_road(path_root, _make_road_points(Vector3(0, 0, -92), Vector3(0, 0, 92), 28, 0.0), 2.3, theme_id, mat_cobble)
	var west_end := -54.0 if is_coastal else -92.0
	_build_ribbon_road(path_root, _make_road_points(Vector3(west_end, 0, 0), Vector3(92, 0, 0), 28, 0.0), 2.3, theme_id, mat_cobble)

	# 2. Her Karakterin Özgün Bölge Konumlarını Merkeze ve Birbirine Bağlayan Geniş Taş Caddeler
	for k in ["home", "work", "market", "social", "basin", "farm"]:
		var zp: Vector3 = layout[k]
		_build_ribbon_road(path_root, _make_road_points(hub, zp, 16, 2.2), 1.75, theme_id, mat_cobble)

	_build_ribbon_road(path_root, _make_road_points(layout["home"], layout["market"], 16, -2.5), 1.55, theme_id, mat_cobble)
	_build_ribbon_road(path_root, _make_road_points(layout["market"], layout["social"], 16, 2.0), 1.55, theme_id, mat_cobble)
	_build_ribbon_road(path_root, _make_road_points(layout["work"], layout["basin"], 16, -2.0), 1.55, theme_id, mat_cobble)

	# Merkez Kavşak Meydanı ve Anıtsal Dikilitaş / Şehir Çeşmesi
	var hub_y := sample_height(0.0, 0.0, theme_id)
	var hub_disc := CylinderMesh.new()
	hub_disc.top_radius = 6.8
	hub_disc.bottom_radius = 7.2
	hub_disc.height = 0.10
	var hd_mi := CharacterMeshBuilder._add_mesh(path_root, hub_disc, mat_cobble, Vector3(0.0, hub_y + 0.035, 0.0))
	hd_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# =============================================================================
# 4 ANA ETKİLEŞİM BÖLGESİ (DİNAMİK KOORDİNATLARDA BÜYÜK ÖLÇEKLİ KURULUM)
# =============================================================================
static func _build_home_zone(parent: Node3D, theme_id: String, center: Vector3, mat_stone: Material, mat_cobble: Material) -> void:
	var home_root := Node3D.new()
	home_root.name = "KonaklamaAlani"
	var hy := sample_height(center.x, center.z, theme_id)
	home_root.position = Vector3(center.x, hy, center.z)
	parent.add_child(home_root)

	var patio := CylinderMesh.new()
	patio.top_radius = 9.5
	patio.bottom_radius = 10.0
	patio.height = 0.10
	var p_mi := CharacterMeshBuilder._add_mesh(home_root, patio, mat_cobble, Vector3(0.0, 0.03, -0.6), Vector3.ZERO, Vector3(1.22, 1.0, 0.92))
	p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat_wood := RealisticShaders.get_wood_mat(Color(0.88, 0.80, 0.72), 0.58)
	var layout := CityArchitect3D.get_city_layout(theme_id)
	var mat_plaster := RealisticShaders.get_plaster_mat(layout.get("wall_tint", Color(0.96, 0.93, 0.87)), 0.36)
	var mat_roof := RealisticShaders.get_roof_mat(layout.get("roof_tint", Color(0.95, 0.88, 0.82)), 0.48)

	for side in [-1.0, 1.0]:
		var low_wall := BoxMesh.new()
		low_wall.size = Vector3(0.42, 0.68, 7.2)
		CharacterMeshBuilder._add_mesh(home_root, low_wall, mat_stone, Vector3(side * 8.8, 0.34, -1.2))

	var house_body := StaticBody3D.new()
	house_body.position = Vector3(0.0, 0.0, 3.0)
	home_root.add_child(house_body)
	var h_col := CollisionShape3D.new()
	var h_shape := BoxShape3D.new()
	h_shape.size = Vector3(7.6, 4.0, 4.2)
	h_col.shape = h_shape
	h_col.position = Vector3(0.0, 2.0, 0.0)
	house_body.add_child(h_col)

	_build_themed_house_mesh(house_body, theme_id, mat_stone, mat_wood, mat_plaster, mat_roof)


static func _build_themed_house_mesh(house_body: Node3D, theme_id: String, mat_stone: Material, mat_wood: Material, mat_plaster: Material, mat_roof: Material) -> void:
	var mat_dark_wood := RealisticShaders.get_wood_mat(Color(0.56, 0.44, 0.34), 0.65)
	var mat_clay := RealisticShaders.get_roof_mat(Color(0.90, 0.74, 0.62), 0.85)

	var plinth := BoxMesh.new()
	plinth.size = Vector3(6.8, 0.50, 3.8)
	CharacterMeshBuilder._add_mesh(house_body, plinth, mat_stone, Vector3(0.0, 0.25, 0.0))

	var chimney := BoxMesh.new()
	chimney.size = Vector3(0.54, 1.5, 0.54)
	CharacterMeshBuilder._add_mesh(house_body, chimney, mat_stone, Vector3(-2.0, 3.4, 0.45))

	var wall_mat: Material = mat_stone if (theme_id == "hittite_palace" or theme_id == "urartian_quarry" or theme_id == "seljuk_caravanserai") else mat_plaster
	var walls := BoxMesh.new()
	walls.size = Vector3(6.4, 2.55, 3.5)
	CharacterMeshBuilder._add_mesh(house_body, walls, wall_mat, Vector3(0.0, 1.72, 0.0))

	for cx in [-3.18, 3.18]:
		for cz in [-1.72, 1.72]:
			var post := BoxMesh.new()
			post.size = Vector3(0.18, 2.58, 0.18)
			CharacterMeshBuilder._add_mesh(house_body, post, mat_dark_wood, Vector3(cx, 1.72, cz))

	var lintel_beam := BoxMesh.new()
	lintel_beam.size = Vector3(6.58, 0.16, 3.66)
	CharacterMeshBuilder._add_mesh(house_body, lintel_beam, mat_dark_wood, Vector3(0.0, 2.96, 0.0))

	var door_frame := BoxMesh.new()
	door_frame.size = Vector3(1.20, 2.0, 0.16)
	CharacterMeshBuilder._add_mesh(house_body, door_frame, mat_stone, Vector3(0.0, 1.40, -1.76))
	var door_leaf := BoxMesh.new()
	door_leaf.size = Vector3(0.94, 1.82, 0.18)
	CharacterMeshBuilder._add_mesh(house_body, door_leaf, mat_dark_wood, Vector3(0.0, 1.34, -1.78))

	for wx in [-1.96, 1.96]:
		var win_frame := BoxMesh.new()
		win_frame.size = Vector3(0.98, 0.98, 0.14)
		CharacterMeshBuilder._add_mesh(house_body, win_frame, mat_dark_wood, Vector3(wx, 1.76, -1.76))

	var roof_i := PrismMesh.new()
	roof_i.size = Vector3(7.0, 1.08, 4.05)
	CharacterMeshBuilder._add_mesh(house_body, roof_i, mat_roof, Vector3(0.0, 3.55, 0.0))

	var pergola := BoxMesh.new()
	pergola.size = Vector3(4.8, 0.10, 1.55)
	CharacterMeshBuilder._add_mesh(house_body, pergola, mat_wood, Vector3(0.0, 2.58, -2.45))
	for px in [-2.2, 2.2]:
		var p_post := CylinderMesh.new()
		p_post.top_radius = 0.07
		p_post.bottom_radius = 0.08
		p_post.height = 2.52
		CharacterMeshBuilder._add_mesh(house_body, p_post, mat_wood, Vector3(px, 1.26, -3.05))

	for ax in [-1.45, 1.55]:
		var amph := SphereMesh.new()
		amph.radius = 0.24
		amph.height = 0.64
		CharacterMeshBuilder._add_mesh(house_body, amph, mat_clay, Vector3(ax, 0.56, -2.15))


static func _build_work_zone(parent: Node3D, theme_id: String, center: Vector3, mat_stone: Material, mat_cobble: Material, _mat_fertile: Material, mat_water: Material) -> void:
	var work_root := Node3D.new()
	work_root.name = "CalismaAlani"
	var wy := sample_height(center.x, center.z, theme_id)
	work_root.position = Vector3(center.x, wy, center.z)
	parent.add_child(work_root)

	var pad := CylinderMesh.new()
	pad.top_radius = 10.5
	pad.bottom_radius = 11.0
	pad.height = 0.09
	var pad_mi := CharacterMeshBuilder._add_mesh(work_root, pad, mat_cobble, Vector3(2.0, 0.03, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 1.2))
	pad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat_wood := RealisticShaders.get_wood_mat(Color(0.88, 0.80, 0.72), 0.58)
	var mat_steel := RealisticShaders.get_metal_mat(Color(0.32, 0.35, 0.40), 0.38, 0.82)
	var mat_linen := RealisticShaders.get_cloth_mat(Color(0.92, 0.89, 0.82), 1.4)

	match theme_id:
		"ionian_coast", "coastal_desalination":
			# 260m uzunluğunda dev Ege Denizi ve 4 Büyük Liman İskelesi + Yelkenli Ticaret Gemileri!
			var sea := BoxMesh.new()
			sea.size = Vector3(95.0, 0.50, 290.0)
			CharacterMeshBuilder._add_mesh(work_root, sea, mat_water, Vector3(-52.0, -0.34 - wy, 0.0))
			for pz in [-24.0, -8.0, 8.0, 24.0]:
				var pier := BoxMesh.new()
				pier.size = Vector3(16.5, 0.22, 3.2)
				CharacterMeshBuilder._add_mesh(work_root, pier, mat_wood, Vector3(-11.0, 0.48, pz))
				for pile_x in [-4.0, -8.5, -13.0, -17.5]:
					for pile_z in [-1.3, 1.3]:
						var p_leg := CylinderMesh.new()
						p_leg.top_radius = 0.12
						p_leg.bottom_radius = 0.14
						p_leg.height = 1.6
						CharacterMeshBuilder._add_mesh(work_root, p_leg, mat_wood, Vector3(pile_x, 0.0, pz + pile_z))
				var boat_node := Node3D.new()
				boat_node.position = Vector3(-16.5, -0.02 - wy, pz + 3.4)
				boat_node.rotation_degrees.y = 14.0
				work_root.add_child(boat_node)
				var hull := SphereMesh.new()
				hull.radius = 1.65
				hull.height = 1.25
				CharacterMeshBuilder._add_mesh(boat_node, hull, mat_wood, Vector3.ZERO, Vector3.ZERO, Vector3(2.6, 0.55, 0.88))
				var mast := CylinderMesh.new()
				mast.top_radius = 0.06
				mast.bottom_radius = 0.08
				mast.height = 3.6
				CharacterMeshBuilder._add_mesh(boat_node, mast, mat_wood, Vector3(0.15, 1.8, 0.0))
				var sail := BoxMesh.new()
				sail.size = Vector3(0.06, 1.85, 2.35)
				CharacterMeshBuilder._add_mesh(boat_node, sail, mat_linen, Vector3(0.20, 2.2, 0.0), Vector3(0.0, 16.0, 0.0))

		"urartian_quarry":
			var mat_basalt := RealisticShaders.get_stone_mat(Color(0.55, 0.52, 0.48), 0.35)
			for i in range(7):
				var rock_m := SphereMesh.new()
				rock_m.radius = 4.2
				rock_m.height = 6.8 + float(i % 2) * 2.2
				CharacterMeshBuilder._add_mesh(work_root, rock_m, mat_basalt, Vector3(-12.5, 2.4, -18.0 + float(i) * 6.0), Vector3.ZERO, Vector3(1.2, 1.0, 1.2))

		"hittite_palace":
			var palace_podium := BoxMesh.new()
			palace_podium.size = Vector3(10.5, 1.4, 26.0)
			CharacterMeshBuilder._add_mesh(work_root, palace_podium, mat_stone, Vector3(-11.0, 0.7, 0.0))
			var palace_hall := BoxMesh.new()
			palace_hall.size = Vector3(7.6, 4.8, 22.0)
			CharacterMeshBuilder._add_mesh(work_root, palace_hall, mat_stone, Vector3(-11.8, 3.6, 0.0))
			for cz in [-8.0, -3.0, 3.0, 8.0]:
				var p_col := CylinderMesh.new()
				p_col.top_radius = 0.38
				p_col.bottom_radius = 0.44
				p_col.height = 4.4
				CharacterMeshBuilder._add_mesh(work_root, p_col, mat_wood, Vector3(-7.2, 3.5, cz))

		"andalusian_noria":
			for wz in [-8.5, 0.0, 8.5]:
				var big_wheel := TorusMesh.new()
				big_wheel.inner_radius = 3.2
				big_wheel.outer_radius = 3.65
				CharacterMeshBuilder._add_mesh(work_root, big_wheel, mat_wood, Vector3(-6.5, 3.6, wz), Vector3(0.0, 90.0, 0.0))

		"modern_dam":
			var dam_wall := BoxMesh.new()
			dam_wall.size = Vector3(6.5, 11.5, 56.0)
			CharacterMeshBuilder._add_mesh(work_root, dam_wall, mat_stone, Vector3(-14.0, 5.5, 0.0))
			var lake := BoxMesh.new()
			lake.size = Vector3(45.0, 0.4, 54.0)
			CharacterMeshBuilder._add_mesh(work_root, lake, mat_water, Vector3(-39.0, 8.8, 0.0))

		"rail_station_1877":
			var station := BoxMesh.new()
			station.size = Vector3(7.5, 4.6, 20.0)
			CharacterMeshBuilder._add_mesh(work_root, station, RealisticShaders.get_plaster_mat(Color(0.76, 0.46, 0.38), 0.38), Vector3(-11.5, 2.3, 0.0))
			var loco_boiler := CapsuleMesh.new()
			loco_boiler.radius = 0.95
			loco_boiler.height = 6.2
			CharacterMeshBuilder._add_mesh(work_root, loco_boiler, mat_steel, Vector3(-5.8, 1.65, -4.2), Vector3(90.0, 0.0, 0.0))

		_:
			var mason_hall := BoxMesh.new()
			mason_hall.size = Vector3(7.8, 4.0, 18.5)
			CharacterMeshBuilder._add_mesh(work_root, mason_hall, mat_stone, Vector3(-10.5, 2.0, 0.0))
			var roof_w := PrismMesh.new()
			roof_w.size = Vector3(8.4, 1.3, 19.2)
			CharacterMeshBuilder._add_mesh(work_root, roof_w, RealisticShaders.get_roof_mat(), Vector3(-10.5, 4.65, 0.0))


static func _build_marketplace_zone(parent: Node3D, theme_id: String, center: Vector3, mat_stone: Material, mat_cobble: Material) -> void:
	var market_root := Node3D.new()
	market_root.name = "PazarAlani"
	var my := sample_height(center.x, center.z, theme_id)
	market_root.position = Vector3(center.x, my, center.z)
	parent.add_child(market_root)

	var bazaar_floor := CylinderMesh.new()
	bazaar_floor.top_radius = 12.6
	bazaar_floor.bottom_radius = 13.0
	bazaar_floor.height = 0.10
	var bf_mi := CharacterMeshBuilder._add_mesh(market_root, bazaar_floor, mat_cobble, Vector3(0.0, 0.03, 0.0))
	bf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat_wood := RealisticShaders.get_wood_mat(Color(0.88, 0.82, 0.74), 0.58)
	var mat_canopy_rust := RealisticShaders.get_awning_mat(Color(0.98, 0.94, 0.88), 0.65)
	var mat_canopy_olive := RealisticShaders.get_awning_mat(Color(0.84, 0.90, 0.80), 0.65)
	var mat_clay := RealisticShaders.get_roof_mat(Color(0.90, 0.76, 0.64), 0.85)
	var mat_burlap := RealisticShaders.get_cloth_mat(Color(0.80, 0.70, 0.54), 1.40)

	# Büyük Şehir Çarşısı: 6 komşu esnaf tezgâhı!
	var neighbor_stalls := [
		{"pos": Vector3(6.2, 0.0, -4.8), "rot": -28.0, "mat": mat_canopy_olive},
		{"pos": Vector3(6.6, 0.0, 4.8), "rot": -152.0, "mat": mat_canopy_rust},
		{"pos": Vector3(-6.4, 0.0, -5.2), "rot": 24.0, "mat": mat_canopy_rust},
		{"pos": Vector3(-6.6, 0.0, 4.6), "rot": 148.0, "mat": mat_canopy_olive},
		{"pos": Vector3(0.5, 0.0, -8.4), "rot": 0.0, "mat": mat_canopy_rust},
		{"pos": Vector3(0.5, 0.0, 8.4), "rot": 180.0, "mat": mat_canopy_olive}
	]
	for ns in neighbor_stalls:
		var st_node := Node3D.new()
		st_node.position = ns["pos"]
		st_node.rotation_degrees.y = float(ns["rot"])
		market_root.add_child(st_node)

		var tbl_top := BoxMesh.new()
		tbl_top.size = Vector3(2.8, 0.12, 1.38)
		CharacterMeshBuilder._add_mesh(st_node, tbl_top, mat_wood, Vector3(0.0, 0.84, 0.0))
		var tbl_base := BoxMesh.new()
		tbl_base.size = Vector3(2.6, 0.78, 1.22)
		CharacterMeshBuilder._add_mesh(st_node, tbl_base, mat_wood, Vector3(0.0, 0.39, 0.0))

		var top_c := BoxMesh.new()
		top_c.size = Vector3(3.1, 0.07, 1.88)
		CharacterMeshBuilder._add_mesh(st_node, top_c, ns["mat"], Vector3(0.0, 2.34, 0.04), Vector3(8.0, 0.0, 0.0))
		for sx in [-1.24, 1.24]:
			for sz in [-0.52, 0.52]:
				var pole := CylinderMesh.new()
				pole.top_radius = 0.055
				pole.bottom_radius = 0.065
				pole.height = 2.32
				CharacterMeshBuilder._add_mesh(st_node, pole, mat_wood, Vector3(sx, 1.16, sz))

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

	var m_col := CylinderMesh.new()
	m_col.top_radius = 0.22
	m_col.bottom_radius = 0.30
	m_col.height = 3.2
	CharacterMeshBuilder._add_mesh(market_root, m_col, mat_stone, Vector3(1.2, 1.6, 0.4))


static func _build_social_zone(parent: Node3D, era_id: String, theme_id: String, center: Vector3, mat_stone: Material, mat_cobble: Material) -> void:
	var social_root := Node3D.new()
	social_root.name = "ToplumsalAlan"
	var sy := sample_height(center.x, center.z, theme_id)
	social_root.position = Vector3(center.x, sy, center.z)
	parent.add_child(social_root)

	var square := CylinderMesh.new()
	square.top_radius = 14.5
	square.bottom_radius = 15.0
	square.height = 0.10
	var sq_mi := CharacterMeshBuilder._add_mesh(social_root, square, mat_cobble, Vector3(-0.5, 0.03, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 1.15))
	sq_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var well_ring := TorusMesh.new()
	well_ring.inner_radius = 1.15
	well_ring.outer_radius = 1.52
	CharacterMeshBuilder._add_mesh(social_root, well_ring, mat_stone, Vector3(-1.8, 0.45, 0.0), Vector3.ZERO, Vector3(1.0, 2.2, 1.0))

	for bz in [-6.2, 6.2]:
		var bench := BoxMesh.new()
		bench.size = Vector3(4.2, 0.48, 0.68)
		CharacterMeshBuilder._add_mesh(social_root, bench, mat_stone, Vector3(-1.8, 0.24, bz))

	var sanct_body := StaticBody3D.new()
	sanct_body.position = Vector3(9.5, 0.0, -3.5)
	social_root.add_child(sanct_body)
	var s_col := CollisionShape3D.new()
	var s_box := BoxShape3D.new()
	s_box.size = Vector3(6.2, 6.8, 13.5)
	s_col.shape = s_box
	s_col.position = Vector3(0.0, 3.4, 0.0)
	sanct_body.add_child(s_col)

	var layout := CityArchitect3D.get_city_layout(theme_id)
	var mat_roof := RealisticShaders.get_roof_mat(layout.get("roof_tint", Color(0.92, 0.78, 0.68)))
	var mat_plaster := RealisticShaders.get_plaster_mat(layout.get("wall_tint", Color(0.95, 0.92, 0.86)))

	var podium := BoxMesh.new()
	podium.size = Vector3(6.0, 1.1, 13.2)
	CharacterMeshBuilder._add_mesh(sanct_body, podium, mat_stone, Vector3(0.0, 0.55, 0.0))

	if era_id == "era_1_antiquity":
		var cella := BoxMesh.new()
		cella.size = Vector3(3.8, 4.4, 10.6)
		CharacterMeshBuilder._add_mesh(sanct_body, cella, mat_plaster, Vector3(0.8, 3.3, 0.0))
		for cz in [-4.8, -2.4, 0.0, 2.4, 4.8]:
			var t_col := CylinderMesh.new()
			t_col.top_radius = 0.36
			t_col.bottom_radius = 0.44
			t_col.height = 4.5
			CharacterMeshBuilder._add_mesh(sanct_body, t_col, mat_stone, Vector3(-1.9, 3.35, cz))
		var entablature := BoxMesh.new()
		entablature.size = Vector3(5.8, 0.52, 13.0)
		CharacterMeshBuilder._add_mesh(sanct_body, entablature, mat_stone, Vector3(0.0, 5.85, 0.0))
		var pediment := PrismMesh.new()
		pediment.size = Vector3(13.2, 1.65, 5.9)
		CharacterMeshBuilder._add_mesh(sanct_body, pediment, mat_roof, Vector3(0.0, 6.92, 0.0), Vector3(0.0, 90.0, 0.0))
	else:
		var hall_b := BoxMesh.new()
		hall_b.size = Vector3(5.4, 4.5, 12.2)
		CharacterMeshBuilder._add_mesh(sanct_body, hall_b, mat_stone, Vector3(0.0, 3.35, 0.0))
		var dome_m := SphereMesh.new()
		dome_m.radius = 3.2
		dome_m.height = 3.4
		CharacterMeshBuilder._add_mesh(sanct_body, dome_m, mat_roof, Vector3(0.0, 5.9, 0.0))


# =============================================================================
# BÜYÜK ŞEHİR KORULARI, BULVAR SELVİLERİ VE PARK AĞAÇLARI
# =============================================================================
static func _populate_city_parks_and_groves(parent: Node3D, theme_id: String, layout: Dictionary, _mat_stone: Material, _mat_wood: Material) -> Array[MeshInstance3D]:
	var details_root := Node3D.new()
	details_root.name = "CityParksAndGroves"
	parent.add_child(details_root)

	var mat_trunk := RealisticShaders.get_bark_mat(Color(0.88, 0.82, 0.75), 0.90)
	var mat_foliage := RealisticShaders.get_foliage_mat(Color(0.90, 0.94, 0.84), 0.72)
	var mat_cypress := RealisticShaders.get_foliage_mat(Color(0.68, 0.78, 0.64), 0.85)
	var canopies: Array[MeshInstance3D] = []
	var is_coastal: bool = bool(layout.get("coastal", false))
	var has_river: bool = bool(layout.get("has_river", false))

	var rng := RandomNumberGenerator.new()
	rng.seed = theme_id.hash() + 4242

	# 26 adet büyük şehir çınarı/zeytin ağacı
	for _i in range(26):
		var tx := rng.randf_range(-84.0, 84.0)
		var tz := rng.randf_range(-84.0, 84.0)
		if is_coastal and tx < -44.0:
			continue
		if has_river and absf(tz + 2.0) < 10.0:
			continue
		if CityArchitect3D._is_near_key_zone(Vector2(tx, tz), layout, 13.0):
			continue
		if absf(tx) < 5.5 or absf(tz) < 5.5:
			continue
		var ty := sample_height(tx, tz, theme_id)
		var sc := rng.randf_range(1.15, 1.65)
		var t_node := Node3D.new()
		t_node.position = Vector3(tx, ty, tz)
		t_node.scale = Vector3.ONE * sc
		details_root.add_child(t_node)

		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.19
		trunk.bottom_radius = 0.31
		trunk.height = 2.0
		CharacterMeshBuilder._add_mesh(t_node, trunk, mat_trunk, Vector3(0.0, 1.0, 0.0))

		for leaf_cfg in [
			{"pos": Vector3(0.0, 2.82, 0.0), "scl": Vector3(1.38, 0.82, 1.35)},
			{"pos": Vector3(-0.78, 2.48, 0.36), "scl": Vector3(1.05, 0.72, 1.02)},
			{"pos": Vector3(0.80, 2.50, -0.32), "scl": Vector3(1.08, 0.74, 1.0)}
		]:
			var crown := SphereMesh.new()
			crown.radius = 0.96
			crown.height = 1.65
			var c_mi := CharacterMeshBuilder._add_mesh(t_node, crown, mat_foliage, leaf_cfg["pos"], Vector3.ZERO, leaf_cfg["scl"])
			canopies.append(c_mi)

	# Ana İmparatorluk Bulvarları Boyunca Selvi Ağaçları Dizisi
	for step_c in [-72.0, -52.0, -32.0, -14.0, 14.0, 32.0, 52.0, 72.0]:
		for side_x in [-4.5, 4.5]:
			var cy := sample_height(side_x, step_c, theme_id)
			var tr := CylinderMesh.new()
			tr.top_radius = 0.11
			tr.bottom_radius = 0.16
			tr.height = 1.2
			CharacterMeshBuilder._add_mesh(details_root, tr, mat_trunk, Vector3(side_x, cy + 0.60, step_c))
			var cone_c := CylinderMesh.new()
			cone_c.top_radius = 0.15
			cone_c.bottom_radius = 0.58
			cone_c.height = 3.6
			CharacterMeshBuilder._add_mesh(details_root, cone_c, mat_cypress, Vector3(side_x, cy + 2.6, step_c))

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
