class_name CharacterMeshBuilder
extends RefCounted

const RealisticShaders = preload("res://scripts/RealisticShaders.gd")

## Nano Banana 3 Pro Gerçekçi Kumaş, Ahşap ve Bronz PBR Dokulu 3D Dönem Karakter & Köylü Model Üreticisi


static func make_mat(col: Color, rough: float = 0.72, metal: float = 0.06, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	return m


static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func _get_palette(style: String) -> Dictionary:
	var p := {
		"skin": Color(0.83, 0.63, 0.47),
		"tunic": Color(0.84, 0.78, 0.66),
		"cloak": Color(0.58, 0.16, 0.14),
		"has_cloak": false,
		"legs": Color(0.32, 0.25, 0.19),
		"trim": Color(0.86, 0.68, 0.24),
		"hair": Color(0.16, 0.11, 0.08),
		"long_hair": false,
		"long_robe": false,
		"has_beard": false,
		"has_apron": false,
		"has_vest": false,
		"vest_col": Color(0.38, 0.22, 0.14),
		"apron_col": Color(0.34, 0.20, 0.11),
		"hat": "none",
		"hat_col": Color(0.80, 0.66, 0.38),
		"prop": "none",
		"offhand_prop": "none",
		"shield": false,
		"bracers": false
	}

	match style:
		"ionian_fisherman":
			p["skin"] = Color(0.80, 0.58, 0.41)
			p["tunic"] = Color(0.90, 0.87, 0.78)
			p["trim"] = Color(0.14, 0.48, 0.70)
			p["legs"] = Color(0.78, 0.56, 0.40)
			p["hat"] = "petasos_straw"
			p["hat_col"] = Color(0.85, 0.72, 0.40)
			p["prop"] = "fishing_rod_with_fish"
			p["offhand_prop"] = "fish_basket"
			p["has_cloak"] = true
			p["cloak"] = Color(0.18, 0.50, 0.68) # Omuzda mavi denizci balık ağı kuşağı
		"urartian_craftsman":
			p["tunic"] = Color(0.62, 0.23, 0.15)
			p["trim"] = Color(0.80, 0.56, 0.20)
			p["legs"] = Color(0.26, 0.21, 0.17)
			p["has_beard"] = true
			p["long_hair"] = true
			p["has_apron"] = true
			p["apron_col"] = Color(0.35, 0.21, 0.11)
			p["hat"] = "bronze_band"
			p["hat_col"] = Color(0.80, 0.56, 0.22)
			p["prop"] = "hammer"
			p["offhand_prop"] = "stone_chisel"
			p["bracers"] = true
		"hittite_ruler":
			p["tunic"] = Color(0.90, 0.85, 0.74)
			p["cloak"] = Color(0.60, 0.13, 0.14)
			p["has_cloak"] = true
			p["trim"] = Color(0.88, 0.68, 0.22)
			p["long_robe"] = true
			p["long_hair"] = true
			p["hat"] = "hittite_cone"
			p["hat_col"] = Color(0.85, 0.77, 0.58)
			p["prop"] = "lituus"
			p["bracers"] = true

		"antiquity_farmer":
			p["tunic"] = Color(0.76, 0.66, 0.46)
			p["trim"] = Color(0.48, 0.34, 0.18)
			p["hat"] = "petasos_straw"
			p["hat_col"] = Color(0.78, 0.65, 0.34)
			p["prop"] = "sickle"
			p["offhand_prop"] = "wheat_bundle"
		"antiquity_priest":
			p["tunic"] = Color(0.94, 0.91, 0.83)
			p["cloak"] = Color(0.88, 0.72, 0.26)
			p["has_cloak"] = true
			p["trim"] = Color(0.90, 0.72, 0.22)
			p["long_robe"] = true
			p["has_beard"] = true
			p["hat"] = "hittite_cone"
			p["hat_col"] = Color(0.93, 0.88, 0.70)
			p["prop"] = "chalice"
		"antiquity_warrior":
			p["tunic"] = Color(0.70, 0.48, 0.20)
			p["trim"] = Color(0.56, 0.16, 0.12)
			p["legs"] = Color(0.34, 0.25, 0.18)
			p["hat"] = "bronze_helmet"
			p["hat_col"] = Color(0.78, 0.55, 0.22)
			p["prop"] = "spear"
			p["shield"] = true
			p["bracers"] = true

		"seljuk_warden":
			p["tunic"] = Color(0.10, 0.44, 0.54)
			p["cloak"] = Color(0.08, 0.30, 0.42)
			p["has_cloak"] = true
			p["trim"] = Color(0.88, 0.70, 0.24)
			p["long_robe"] = true
			p["has_beard"] = true
			p["hat"] = "seljuk_bork"
			p["hat_col"] = Color(0.30, 0.19, 0.12)
			p["prop"] = "scroll"
		"maya_astronomer":
			p["skin"] = Color(0.74, 0.52, 0.36)
			p["tunic"] = Color(0.93, 0.91, 0.85)
			p["cloak"] = Color(0.10, 0.64, 0.46)
			p["has_cloak"] = true
			p["trim"] = Color(0.12, 0.72, 0.50)
			p["long_robe"] = true
			p["long_hair"] = true
			p["hat"] = "maya_plume"
			p["hat_col"] = Color(0.10, 0.74, 0.52)
			p["prop"] = "scroll"
		"andalusian_engineer":
			p["tunic"] = Color(0.50, 0.30, 0.17)
			p["has_vest"] = true
			p["vest_col"] = Color(0.32, 0.20, 0.12)
			p["trim"] = Color(0.86, 0.68, 0.22)
			p["long_robe"] = true
			p["has_beard"] = true
			p["hat"] = "turban"
			p["hat_col"] = Color(0.92, 0.80, 0.48)
			p["prop"] = "astrolabe"
		"medieval_farmer":
			p["tunic"] = Color(0.58, 0.48, 0.34)
			p["has_vest"] = true
			p["vest_col"] = Color(0.36, 0.26, 0.16)
			p["trim"] = Color(0.35, 0.24, 0.14)
			p["hat"] = "felt_cap"
			p["hat_col"] = Color(0.46, 0.35, 0.22)
			p["prop"] = "sickle"
			p["offhand_prop"] = "wheat_bundle"
		"medieval_priest":
			p["tunic"] = Color(0.16, 0.24, 0.44)
			p["cloak"] = Color(0.12, 0.18, 0.34)
			p["has_cloak"] = true
			p["trim"] = Color(0.84, 0.72, 0.34)
			p["long_robe"] = true
			p["has_beard"] = true
			p["hat"] = "turban"
			p["hat_col"] = Color(0.95, 0.95, 0.91)
			p["prop"] = "ledger"
		"medieval_warrior":
			p["tunic"] = Color(0.48, 0.50, 0.55)
			p["trim"] = Color(0.14, 0.45, 0.54)
			p["hat"] = "steel_helmet"
			p["hat_col"] = Color(0.64, 0.67, 0.72)
			p["prop"] = "curved_sabre"
			p["shield"] = true

		"ottoman_kadi":
			p["tunic"] = Color(0.46, 0.12, 0.18)
			p["cloak"] = Color(0.14, 0.18, 0.32)
			p["has_cloak"] = true
			p["trim"] = Color(0.86, 0.70, 0.26)
			p["long_robe"] = true
			p["has_beard"] = true
			p["hat"] = "turban"
			p["hat_col"] = Color(0.95, 0.93, 0.88)
			p["prop"] = "ledger"
		"anatolian_seedkeeper":
			p["tunic"] = Color(0.88, 0.84, 0.75)
			p["has_vest"] = true
			p["vest_col"] = Color(0.56, 0.30, 0.16)
			p["trim"] = Color(0.88, 0.72, 0.24)
			p["legs"] = Color(0.26, 0.22, 0.18)
			p["hat"] = "headscarf"
			p["hat_col"] = Color(0.74, 0.24, 0.18)
			p["prop"] = "wheat_sheaf"
		"hydro_rail_engineer":
			p["tunic"] = Color(0.24, 0.29, 0.36)
			p["has_vest"] = true
			p["vest_col"] = Color(0.42, 0.30, 0.18)
			p["trim"] = Color(0.78, 0.60, 0.24)
			p["legs"] = Color(0.16, 0.18, 0.22)
			p["hat"] = "peaked_cap"
			p["hat_col"] = Color(0.18, 0.22, 0.28)
			p["prop"] = "wrench"
		"early_modern_farmer":
			p["tunic"] = Color(0.78, 0.72, 0.60)
			p["has_vest"] = true
			p["vest_col"] = Color(0.48, 0.32, 0.18)
			p["trim"] = Color(0.58, 0.20, 0.16)
			p["hat"] = "felt_cap"
			p["hat_col"] = Color(0.52, 0.38, 0.24)
			p["prop"] = "sickle"
			p["offhand_prop"] = "wheat_bundle"
		"early_modern_priest":
			p["tunic"] = Color(0.16, 0.35, 0.24)
			p["long_robe"] = true
			p["has_beard"] = true
			p["hat"] = "turban"
			p["hat_col"] = Color(0.95, 0.95, 0.92)
			p["prop"] = "ledger"
		"early_modern_warrior":
			p["tunic"] = Color(0.16, 0.24, 0.42)
			p["trim"] = Color(0.80, 0.66, 0.22)
			p["legs"] = Color(0.14, 0.18, 0.28)
			p["hat"] = "fez"
			p["hat_col"] = Color(0.70, 0.12, 0.14)
			p["prop"] = "curved_sabre"

		"climate_director":
			p["tunic"] = Color(0.14, 0.34, 0.54)
			p["has_vest"] = true
			p["vest_col"] = Color(0.10, 0.22, 0.36)
			p["trim"] = Color(0.22, 0.76, 0.98)
			p["legs"] = Color(0.18, 0.20, 0.24)
			p["hat"] = "hardhat"
			p["hat_col"] = Color(0.18, 0.60, 0.92)
			p["prop"] = "tablet"
		"agro_engineer":
			p["tunic"] = Color(0.86, 0.84, 0.76)
			p["has_vest"] = true
			p["vest_col"] = Color(0.24, 0.46, 0.22)
			p["trim"] = Color(0.84, 0.68, 0.26)
			p["legs"] = Color(0.34, 0.30, 0.22)
			p["hat"] = "petasos_straw"
			p["hat_col"] = Color(0.80, 0.70, 0.46)
			p["prop"] = "digital_moisture_meter"
		"desalination_specialist":
			p["tunic"] = Color(0.10, 0.44, 0.50)
			p["trim"] = Color(0.95, 0.84, 0.18)
			p["legs"] = Color(0.16, 0.20, 0.24)
			p["hat"] = "hardhat"
			p["hat_col"] = Color(0.95, 0.97, 0.99)
			p["prop"] = "salinity_flask"
		"modern_farmer":
			p["tunic"] = Color(0.76, 0.34, 0.20)
			p["has_vest"] = true
			p["vest_col"] = Color(0.22, 0.38, 0.58)
			p["legs"] = Color(0.20, 0.32, 0.50)
			p["hat"] = "peaked_cap"
			p["hat_col"] = Color(0.84, 0.66, 0.26)
			p["prop"] = "digital_moisture_meter"
		"modern_priest":
			p["tunic"] = Color(0.32, 0.26, 0.46)
			p["long_hair"] = true
			p["trim"] = Color(0.26, 0.80, 0.66)
			p["legs"] = Color(0.20, 0.20, 0.24)
			p["prop"] = "tablet"
		"modern_warrior":
			p["tunic"] = Color(0.92, 0.44, 0.10)
			p["trim"] = Color(0.94, 0.96, 0.24)
			p["legs"] = Color(0.16, 0.20, 0.26)
			p["hat"] = "hardhat"
			p["hat_col"] = Color(0.95, 0.78, 0.14)
			p["prop"] = "rescue_radio"

		# --- GEZEN KÖYLÜ / TÜCCAR / ZANAATKÂR TİPLERİ ---
		"villager_water_carrier":
			p["tunic"] = Color(0.74, 0.62, 0.48)
			p["has_cloak"] = true
			p["cloak"] = Color(0.24, 0.52, 0.64)
			p["long_robe"] = true
			p["hat"] = "headscarf"
			p["hat_col"] = Color(0.86, 0.78, 0.62)
			p["prop"] = "amphora_carry"
		"villager_merchant":
			p["tunic"] = Color(0.56, 0.32, 0.22)
			p["has_vest"] = true
			p["vest_col"] = Color(0.72, 0.52, 0.22)
			p["hat"] = "turban"
			p["hat_col"] = Color(0.88, 0.80, 0.62)
			p["prop"] = "merchant_scale"
			p["offhand_prop"] = "fish_basket"
		"villager_artisan":
			p["tunic"] = Color(0.48, 0.52, 0.42)
			p["has_apron"] = true
			p["hat"] = "felt_cap"
			p["hat_col"] = Color(0.58, 0.44, 0.28)
			p["prop"] = "hammer"

	return p


## Aynı kıyafeti giyen kişiler birbirine benzemesin: ten, saç, renk, şapka ve boy kişiye göre değişir.
static func _vary_palette(pal: Dictionary, variety: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = variety
	var skins := [Color(0.96, 0.80, 0.68), Color(0.88, 0.70, 0.55), Color(0.78, 0.58, 0.42), Color(0.64, 0.45, 0.31), Color(0.48, 0.32, 0.22)]
	var hairs := [Color(0.12, 0.09, 0.07), Color(0.30, 0.19, 0.11), Color(0.50, 0.32, 0.16), Color(0.66, 0.64, 0.61), Color(0.42, 0.20, 0.10)]
	pal["skin"] = skins[rng.randi() % skins.size()]
	pal["hair"] = hairs[rng.randi() % hairs.size()]
	var shift := rng.randf()
	for key in ["tunic", "cloak", "hat_col", "apron_col", "vest_col"]:
		if pal.has(key):
			var c: Color = pal[key]
			pal[key] = Color.from_hsv(fposmod(c.h + shift, 1.0), clampf(c.s * 0.75, 0.15, 0.48), clampf(c.v * rng.randf_range(0.9, 1.2), 0.30, 0.82))
			shift += 0.13


static func build_character(style: String, variety: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "CharacterRig"
	var pal := _get_palette(style)
	if variety != 0:
		_vary_palette(pal, variety)
		var tall := 0.93 + float(absi(variety) % 13) * 0.01
		root.scale = Vector3(1.0, tall, 1.0)

	var mat_skin := make_mat(pal["skin"], 0.66, 0.02)
	mat_skin.rim_enabled = true
	mat_skin.rim = 0.16
	mat_skin.rim_tint = 0.75
	var mat_tunic := RealisticShaders.get_cloth_mat(pal["tunic"], 2.15)
	var mat_trim := RealisticShaders.get_metal_mat(pal["trim"], 0.38, 0.65)
	var mat_legs := RealisticShaders.get_cloth_mat(pal["legs"], 2.15)
	var mat_hair := RealisticShaders.get_bark_mat(pal["hair"], 2.4)
	var mat_hat := RealisticShaders.get_cloth_mat(pal["hat_col"], 2.0)
	var mat_leather := RealisticShaders.get_wood_mat(Color(0.46, 0.32, 0.22), 1.35)

	# --- YUMUŞAK HATLI EKLEMLİ BACAKLAR (CAPSULEMESH) ---
	var left_leg_piv := Node3D.new()
	left_leg_piv.name = "LeftLegPivot"
	left_leg_piv.position = Vector3(-0.135, 0.74, 0.0)
	root.add_child(left_leg_piv)

	var right_leg_piv := Node3D.new()
	right_leg_piv.name = "RightLegPivot"
	right_leg_piv.position = Vector3(0.135, 0.74, 0.0)
	root.add_child(right_leg_piv)

	var thigh_cap := CapsuleMesh.new()
	thigh_cap.radius = 0.092
	thigh_cap.height = 0.44
	var calf_cap := CapsuleMesh.new()
	calf_cap.radius = 0.076
	calf_cap.height = 0.42
	for lp in [left_leg_piv, right_leg_piv]:
		_add_mesh(lp, thigh_cap, mat_legs, Vector3(0.0, -0.18, 0.0))
		_add_mesh(lp, calf_cap, mat_legs, Vector3(0.0, -0.48, 0.0))
		# Yuvarlatılmış sandalet / çizme
		var foot := CapsuleMesh.new()
		foot.radius = 0.072
		foot.height = 0.25
		_add_mesh(lp, foot, mat_leather, Vector3(0.0, -0.68, 0.045), Vector3(90.0, 0.0, 0.0))

	# --- YUMUŞAK ORGANİK GÖVDE VE KATMANLI KIYAFET ---
	var torso := Node3D.new()
	torso.name = "TorsoNode"
	torso.position = Vector3(0.0, 1.07, 0.0)
	root.add_child(torso)

	var chest_cap := CapsuleMesh.new()
	chest_cap.radius = 0.245
	chest_cap.height = 0.78
	_add_mesh(torso, chest_cap, mat_tunic, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3(1.06, 1.0, 0.84))

	# Omuz yuvarlakları
	var sh_sphere := SphereMesh.new()
	sh_sphere.radius = 0.115
	sh_sphere.height = 0.23
	_add_mesh(torso, sh_sphere, mat_tunic, Vector3(-0.26, 0.26, 0.0))
	_add_mesh(torso, sh_sphere, mat_tunic, Vector3(0.26, 0.26, 0.0))

	# Yelek / Cepken katmanı
	if pal["has_vest"]:
		var vest_mat := RealisticShaders.get_cloth_mat(pal["vest_col"], 2.15)
		var vest_m := CapsuleMesh.new()
		vest_m.radius = 0.256
		vest_m.height = 0.64
		_add_mesh(torso, vest_m, vest_mat, Vector3(0.0, 0.05, -0.01), Vector3.ZERO, Vector3(1.07, 1.0, 0.85))

	# Kemer, Toka ve Yan Kese
	var belt_torus := TorusMesh.new()
	belt_torus.inner_radius = 0.18
	belt_torus.outer_radius = 0.255
	_add_mesh(torso, belt_torus, mat_leather, Vector3(0.0, -0.20, 0.0), Vector3.ZERO, Vector3(1.06, 1.2, 0.86))

	var buckle := SphereMesh.new()
	buckle.radius = 0.045
	buckle.height = 0.09
	_add_mesh(torso, buckle, mat_trim, Vector3(0.0, -0.20, 0.21))

	var pouch := SphereMesh.new()
	pouch.radius = 0.075
	pouch.height = 0.16
	_add_mesh(torso, pouch, mat_leather, Vector3(-0.24, -0.25, 0.08))

	# Kaftan / Cübbe / Hitit Mantosu veya Dalgalı Tunik Eteği
	if pal["long_robe"]:
		var robe_skirt := CylinderMesh.new()
		robe_skirt.top_radius = 0.235
		robe_skirt.bottom_radius = 0.35
		robe_skirt.height = 0.86
		_add_mesh(torso, robe_skirt, mat_tunic, Vector3(0.0, -0.58, 0.0), Vector3.ZERO, Vector3(1.04, 1.0, 0.88))
		var hem_ring := TorusMesh.new()
		hem_ring.inner_radius = 0.30
		hem_ring.outer_radius = 0.355
		_add_mesh(torso, hem_ring, mat_trim, Vector3(0.0, -0.99, 0.0), Vector3.ZERO, Vector3(1.04, 0.8, 0.88))
	else:
		var short_skirt := CylinderMesh.new()
		short_skirt.top_radius = 0.235
		short_skirt.bottom_radius = 0.285
		short_skirt.height = 0.36
		_add_mesh(torso, short_skirt, mat_tunic, Vector3(0.0, -0.35, 0.0), Vector3.ZERO, Vector3(1.04, 1.0, 0.88))
		var s_hem := TorusMesh.new()
		s_hem.inner_radius = 0.24
		s_hem.outer_radius = 0.288
		_add_mesh(torso, s_hem, mat_trim, Vector3(0.0, -0.51, 0.0), Vector3.ZERO, Vector3(1.04, 0.8, 0.88))

	# Portreyle uyumlu çapraz omuz pelerini / şal / Hitit kraliyet mantosu + altın fibula iğnesi
	if pal["has_cloak"]:
		var mat_cloak := RealisticShaders.get_cloth_mat(pal["cloak"], 2.0)
		var sash := TorusMesh.new()
		sash.inner_radius = 0.21
		sash.outer_radius = 0.295
		_add_mesh(torso, sash, mat_cloak, Vector3(0.0, 0.08, 0.0), Vector3(12.0, 0.0, 38.0), Vector3(1.05, 1.2, 0.92))
		var cape_back := CapsuleMesh.new()
		cape_back.radius = 0.24
		cape_back.height = 0.88
		_add_mesh(torso, cape_back, mat_cloak, Vector3(0.0, -0.18, -0.17), Vector3(8.0, 0.0, 0.0), Vector3(1.12, 1.0, 0.35))
		var fibula := SphereMesh.new()
		fibula.radius = 0.042
		fibula.height = 0.084
		_add_mesh(torso, fibula, mat_trim, Vector3(-0.14, 0.24, 0.19))

	if pal["has_apron"]:
		var mat_ap := RealisticShaders.get_cloth_mat(pal["apron_col"], 1.9)
		var apron_front := CapsuleMesh.new()
		apron_front.radius = 0.19
		apron_front.height = 0.68
		_add_mesh(torso, apron_front, mat_ap, Vector3(0.0, -0.18, 0.19), Vector3.ZERO, Vector3(1.0, 1.0, 0.25))

	# Boyun
	var neck := CylinderMesh.new()
	neck.top_radius = 0.075
	neck.bottom_radius = 0.088
	neck.height = 0.18
	_add_mesh(torso, neck, mat_skin, Vector3(0.0, 0.42, 0.0))

	# --- DETAYLI YÜZ, GÖZ, KAŞ, BURUN, SAÇ VE DÖNEM BAŞLIĞI ---
	var head := Node3D.new()
	head.name = "HeadNode"
	head.position = Vector3(0.0, 0.59, 0.0)
	torso.add_child(head)

	var skull := SphereMesh.new()
	skull.radius = 0.195
	skull.height = 0.42
	_add_mesh(head, skull, mat_skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.96, 1.04, 0.98))

	# Kulaklar ve Burun
	var ear := SphereMesh.new()
	ear.radius = 0.042
	ear.height = 0.095
	_add_mesh(head, ear, mat_skin, Vector3(-0.185, 0.0, 0.0))
	_add_mesh(head, ear, mat_skin, Vector3(0.185, 0.0, 0.0))

	var nose := CapsuleMesh.new()
	nose.radius = 0.024
	nose.height = 0.085
	_add_mesh(head, nose, mat_skin, Vector3(0.0, 0.0, 0.188), Vector3(-14.0, 0.0, 0.0))

	# Göz akı, iris ve kaşlar
	var mat_sclera := make_mat(Color(0.97, 0.96, 0.94), 0.25)
	var mat_pupil := make_mat(Color(0.12, 0.08, 0.06), 0.15)
	var sclera_m := SphereMesh.new()
	sclera_m.radius = 0.032
	sclera_m.height = 0.055
	var pupil_m := SphereMesh.new()
	pupil_m.radius = 0.018
	pupil_m.height = 0.036
	var brow_m := CapsuleMesh.new()
	brow_m.radius = 0.014
	brow_m.height = 0.072

	for side in [-1.0, 1.0]:
		_add_mesh(head, sclera_m, mat_sclera, Vector3(side * 0.068, 0.035, 0.166))
		_add_mesh(head, pupil_m, mat_pupil, Vector3(side * 0.068, 0.035, 0.184))
		_add_mesh(head, brow_m, mat_hair, Vector3(side * 0.068, 0.078, 0.175), Vector3(0.0, 0.0, 90.0 - side * 6.0))

	# Arka saç ve omuza dökülen dalgalı saç tutamları
	var hair_cap := SphereMesh.new()
	hair_cap.radius = 0.202
	hair_cap.height = 0.39
	_add_mesh(head, hair_cap, mat_hair, Vector3(0.0, 0.03, -0.035))

	if pal["long_hair"]:
		var lock := CapsuleMesh.new()
		lock.radius = 0.058
		lock.height = 0.32
		_add_mesh(head, lock, mat_hair, Vector3(-0.15, -0.11, -0.05), Vector3(10.0, 0.0, 12.0))
		_add_mesh(head, lock, mat_hair, Vector3(0.15, -0.11, -0.05), Vector3(10.0, 0.0, -12.0))
		_add_mesh(head, lock, mat_hair, Vector3(0.0, -0.13, -0.14))

	# Yumuşak hatlı bıyık ve sakal
	if pal["has_beard"]:
		var beard_main := SphereMesh.new()
		beard_main.radius = 0.135
		beard_main.height = 0.24
		_add_mesh(head, beard_main, mat_hair, Vector3(0.0, -0.115, 0.085), Vector3.ZERO, Vector3(1.05, 1.0, 0.85))
		var mustache := CapsuleMesh.new()
		mustache.radius = 0.022
		mustache.height = 0.12
		_add_mesh(head, mustache, mat_hair, Vector3(0.0, -0.048, 0.178), Vector3(0.0, 0.0, 90.0))

	_build_headwear(head, pal["hat"], mat_hat, mat_trim)

	# --- EKLEMLİ YUMUŞAK KOLLAR, BİLEKLİKLER VE ALETLER ---
	var left_arm_piv := Node3D.new()
	left_arm_piv.name = "LeftArmPivot"
	left_arm_piv.position = Vector3(-0.30, 0.26, 0.0)
	torso.add_child(left_arm_piv)

	var right_arm_piv := Node3D.new()
	right_arm_piv.name = "RightArmPivot"
	right_arm_piv.position = Vector3(0.30, 0.26, 0.0)
	torso.add_child(right_arm_piv)

	var u_arm := CapsuleMesh.new()
	u_arm.radius = 0.076
	u_arm.height = 0.34
	var f_arm := CapsuleMesh.new()
	f_arm.radius = 0.064
	f_arm.height = 0.32
	var hand_sphere := SphereMesh.new()
	hand_sphere.radius = 0.064
	hand_sphere.height = 0.13

	for ap in [left_arm_piv, right_arm_piv]:
		_add_mesh(ap, u_arm, mat_tunic, Vector3(0.0, -0.14, 0.0))
		_add_mesh(ap, f_arm, mat_skin, Vector3(0.0, -0.37, 0.02))
		if pal["bracers"]:
			var bracer := CylinderMesh.new()
			bracer.top_radius = 0.072
			bracer.bottom_radius = 0.068
			bracer.height = 0.13
			_add_mesh(ap, bracer, mat_trim, Vector3(0.0, -0.41, 0.02))
		_add_mesh(ap, hand_sphere, mat_skin, Vector3(0.0, -0.53, 0.03))

	if pal["shield"]:
		var shield_d := SphereMesh.new()
		shield_d.radius = 0.34
		shield_d.height = 0.14
		_add_mesh(left_arm_piv, shield_d, make_mat(pal["hat_col"], 0.32, 0.72), Vector3(-0.09, -0.34, 0.08), Vector3(0.0, 0.0, 90.0))

	var prop_piv := Node3D.new()
	prop_piv.name = "PropPivot"
	prop_piv.position = Vector3(0.0, -0.52, 0.06)
	right_arm_piv.add_child(prop_piv)
	_build_prop(prop_piv, pal["prop"], mat_trim)

	if pal.get("offhand_prop", "none") != "none":
		var off_piv := Node3D.new()
		off_piv.name = "OffhandPropPivot"
		off_piv.position = Vector3(0.0, -0.52, 0.06)
		left_arm_piv.add_child(off_piv)
		_build_prop(off_piv, pal["offhand_prop"], mat_trim)

	return root


static func _build_headwear(head: Node3D, hat_type: String, mat_hat: StandardMaterial3D, mat_trim: StandardMaterial3D) -> void:
	match hat_type:
		"petasos_straw":
			var brim := CylinderMesh.new()
			brim.top_radius = 0.36
			brim.bottom_radius = 0.40
			brim.height = 0.032
			_add_mesh(head, brim, mat_hat, Vector3(0.0, 0.14, -0.01), Vector3(-5.0, 0.0, 0.0))
			var dome := SphereMesh.new()
			dome.radius = 0.20
			dome.height = 0.24
			_add_mesh(head, dome, mat_hat, Vector3(0.0, 0.21, -0.01))
			var ribbon := TorusMesh.new()
			ribbon.inner_radius = 0.17
			ribbon.outer_radius = 0.205
			_add_mesh(head, ribbon, mat_trim, Vector3(0.0, 0.16, -0.01))
		"bronze_band":
			var band := TorusMesh.new()
			band.inner_radius = 0.165
			band.outer_radius = 0.212
			var bmat := make_mat(Color(0.82, 0.58, 0.20), 0.30, 0.78)
			_add_mesh(head, band, bmat, Vector3(0.0, 0.12, 0.0), Vector3.ZERO, Vector3(1.0, 1.3, 1.0))
			var medallion := SphereMesh.new()
			medallion.radius = 0.042
			medallion.height = 0.08
			_add_mesh(head, medallion, bmat, Vector3(0.0, 0.13, 0.20))
		"hittite_cone":
			# Portredeki altın şeritli yüksek kubbeli-konik Hitit kraliyet tacı
			var cone := CylinderMesh.new()
			cone.top_radius = 0.07
			cone.bottom_radius = 0.215
			cone.height = 0.44
			_add_mesh(head, cone, mat_hat, Vector3(0.0, 0.31, 0.0))
			var top_cap := SphereMesh.new()
			top_cap.radius = 0.072
			top_cap.height = 0.12
			_add_mesh(head, top_cap, mat_hat, Vector3(0.0, 0.52, 0.0))
			var rim := TorusMesh.new()
			rim.inner_radius = 0.175
			rim.outer_radius = 0.225
			_add_mesh(head, rim, mat_trim, Vector3(0.0, 0.12, 0.0))
			var front_rib := CapsuleMesh.new()
			front_rib.radius = 0.018
			front_rib.height = 0.42
			_add_mesh(head, front_rib, mat_trim, Vector3(0.0, 0.32, 0.14), Vector3(17.0, 0.0, 0.0))
		"bronze_helmet", "steel_helmet":
			var is_bronze := hat_type == "bronze_helmet"
			var hmat := make_mat(Color(0.78, 0.54, 0.20) if is_bronze else Color(0.66, 0.70, 0.75), 0.26, 0.82)
			var helm := SphereMesh.new()
			helm.radius = 0.218
			helm.height = 0.34
			_add_mesh(head, helm, hmat, Vector3(0.0, 0.14, 0.0))
			var spike := CylinderMesh.new()
			spike.top_radius = 0.015
			spike.bottom_radius = 0.08
			spike.height = 0.22
			_add_mesh(head, spike, hmat, Vector3(0.0, 0.35, 0.0))
		"turban":
			var t_base := TorusMesh.new()
			t_base.inner_radius = 0.12
			t_base.outer_radius = 0.255
			_add_mesh(head, t_base, mat_hat, Vector3(0.0, 0.16, 0.0), Vector3(6.0, 0.0, 0.0), Vector3(1.0, 1.35, 1.0))
			var t_top := SphereMesh.new()
			t_top.radius = 0.19
			t_top.height = 0.26
			_add_mesh(head, t_top, mat_hat, Vector3(0.0, 0.24, 0.0))
			var jewel := SphereMesh.new()
			jewel.radius = 0.038
			jewel.height = 0.076
			_add_mesh(head, jewel, mat_trim, Vector3(0.0, 0.21, 0.23))
		"headscarf":
			var wrap := SphereMesh.new()
			wrap.radius = 0.218
			wrap.height = 0.34
			_add_mesh(head, wrap, mat_hat, Vector3(0.0, 0.09, -0.02))
			var tail := CapsuleMesh.new()
			tail.radius = 0.065
			tail.height = 0.28
			_add_mesh(head, tail, mat_hat, Vector3(-0.15, -0.08, -0.08), Vector3(14.0, 0.0, 14.0))
		"seljuk_bork":
			var fur := TorusMesh.new()
			fur.inner_radius = 0.15
			fur.outer_radius = 0.235
			_add_mesh(head, fur, mat_hat, Vector3(0.0, 0.14, 0.0), Vector3.ZERO, Vector3(1.0, 1.5, 1.0))
			var top_cap := SphereMesh.new()
			top_cap.radius = 0.18
			top_cap.height = 0.28
			_add_mesh(head, top_cap, mat_trim, Vector3(0.0, 0.26, 0.0))
		"maya_plume":
			var band_m := TorusMesh.new()
			band_m.inner_radius = 0.17
			band_m.outer_radius = 0.218
			_add_mesh(head, band_m, mat_trim, Vector3(0.0, 0.13, 0.0))
			for i in range(-2, 3):
				var feather := CapsuleMesh.new()
				feather.radius = 0.032
				feather.height = 0.38
				_add_mesh(head, feather, mat_hat, Vector3(float(i) * 0.06, 0.34, -0.02), Vector3(-10.0, 0.0, float(-i) * 13.0))
		"felt_cap":
			var cap := SphereMesh.new()
			cap.radius = 0.21
			cap.height = 0.28
			_add_mesh(head, cap, mat_hat, Vector3(0.0, 0.15, 0.0))
		"fez":
			var fez_m := CylinderMesh.new()
			fez_m.top_radius = 0.16
			fez_m.bottom_radius = 0.198
			fez_m.height = 0.22
			_add_mesh(head, fez_m, mat_hat, Vector3(0.0, 0.20, 0.0))
		"peaked_cap":
			var crown := CylinderMesh.new()
			crown.top_radius = 0.22
			crown.bottom_radius = 0.20
			crown.height = 0.13
			_add_mesh(head, crown, mat_hat, Vector3(0.0, 0.17, 0.0))
			var visor := BoxMesh.new()
			visor.size = Vector3(0.26, 0.025, 0.16)
			_add_mesh(head, visor, make_mat(Color(0.10, 0.10, 0.12), 0.35), Vector3(0.0, 0.12, 0.18))
		"hardhat":
			var dome_h := SphereMesh.new()
			dome_h.radius = 0.222
			dome_h.height = 0.27
			_add_mesh(head, dome_h, mat_hat, Vector3(0.0, 0.17, 0.0))
			var visor_h := BoxMesh.new()
			visor_h.size = Vector3(0.28, 0.025, 0.14)
			_add_mesh(head, visor_h, mat_hat, Vector3(0.0, 0.12, 0.17))


static func _build_prop(piv: Node3D, prop_type: String, mat_trim: StandardMaterial3D) -> void:
	var mat_wood := RealisticShaders.get_wood_mat(Color(0.84, 0.74, 0.62), 1.15)
	var mat_metal := RealisticShaders.get_metal_mat(Color(0.76, 0.58, 0.28), 0.34, 0.82)
	var mat_steel := RealisticShaders.get_metal_mat(Color(0.66, 0.70, 0.75), 0.30, 0.86)
	var mat_clay := RealisticShaders.get_roof_mat(Color(0.88, 0.72, 0.58), 1.35)

	match prop_type:
		"fishing_rod_with_fish":
			# İyonyalı Balıkçı için gerçek eğimli ahşap olta kamışı, misina, şamandıra ve ucunda gümüş balık! (Yaba yok!)
			var rod_lower := CylinderMesh.new()
			rod_lower.top_radius = 0.015
			rod_lower.bottom_radius = 0.024
			rod_lower.height = 1.05
			_add_mesh(piv, rod_lower, mat_wood, Vector3(0.0, 0.35, 0.18), Vector3(28.0, 0.0, 0.0))
			var rod_tip := CylinderMesh.new()
			rod_tip.top_radius = 0.006
			rod_tip.bottom_radius = 0.015
			rod_tip.height = 0.85
			_add_mesh(piv, rod_tip, mat_wood, Vector3(0.0, 1.04, 0.66), Vector3(48.0, 0.0, 0.0))
			# Misina ipi
			var line_m := CylinderMesh.new()
			line_m.top_radius = 0.003
			line_m.bottom_radius = 0.003
			line_m.height = 0.88
			_add_mesh(piv, line_m, make_mat(Color(0.88, 0.94, 1.0), 0.3), Vector3(0.0, 0.88, 0.98))
			# Kırmızı mantar şamandıra
			var float_b := SphereMesh.new()
			float_b.radius = 0.036
			float_b.height = 0.072
			_add_mesh(piv, float_b, make_mat(Color(0.92, 0.24, 0.18), 0.4), Vector3(0.0, 0.95, 0.98))
			# Gümüş-mavi Ege balığı
			var mat_fish := make_mat(Color(0.52, 0.78, 0.94), 0.25, 0.55)
			var fish_body := SphereMesh.new()
			fish_body.radius = 0.075
			fish_body.height = 0.28
			_add_mesh(piv, fish_body, mat_fish, Vector3(0.0, 0.42, 0.98), Vector3.ZERO, Vector3(0.55, 1.0, 0.85))
			var fish_tail := PrismMesh.new()
			fish_tail.size = Vector3(0.03, 0.12, 0.13)
			_add_mesh(piv, fish_tail, mat_fish, Vector3(0.0, 0.26, 0.98))

		"fish_basket":
			# Hasır örme balık / pazar sepeti
			var mat_wicker := RealisticShaders.get_cloth_mat(Color(0.78, 0.64, 0.38), 2.4)
			var creel := CylinderMesh.new()
			creel.top_radius = 0.14
			creel.bottom_radius = 0.11
			creel.height = 0.24
			_add_mesh(piv, creel, mat_wicker, Vector3(-0.04, -0.06, 0.12))
			var handle_b := TorusMesh.new()
			handle_b.inner_radius = 0.09
			handle_b.outer_radius = 0.115
			_add_mesh(piv, handle_b, mat_wicker, Vector3(-0.04, 0.06, 0.12), Vector3(90.0, 0.0, 0.0))

		"stone_chisel":
			# Urartulu ustanın sol elindeki bronz taş keskisi
			var chisel_b := CylinderMesh.new()
			chisel_b.top_radius = 0.022
			chisel_b.bottom_radius = 0.008
			chisel_b.height = 0.34
			_add_mesh(piv, chisel_b, mat_metal, Vector3(0.0, 0.08, 0.16), Vector3(60.0, 0.0, 0.0))

		"wheat_bundle":
			# Çiftçinin sol kolundaki altın buğday demeti
			var bundle := CapsuleMesh.new()
			bundle.radius = 0.085
			bundle.height = 0.42
			_add_mesh(piv, bundle, make_mat(Color(0.92, 0.76, 0.22), 0.78), Vector3(-0.04, 0.06, 0.14), Vector3(45.0, 0.0, 20.0))

		"curved_sabre":
			# Selçuklu Sipahisi ve Osmanlı Zaptiyesi için eğimli kılıç (Kılıç / Pala)
			var hilt := CylinderMesh.new()
			hilt.top_radius = 0.024
			hilt.bottom_radius = 0.022
			hilt.height = 0.20
			_add_mesh(piv, hilt, mat_metal, Vector3(0.0, 0.04, 0.08), Vector3(55.0, 0.0, 0.0))
			var guard_b := BoxMesh.new()
			guard_b.size = Vector3(0.14, 0.03, 0.04)
			_add_mesh(piv, guard_b, mat_metal, Vector3(0.0, 0.10, 0.16), Vector3(55.0, 0.0, 0.0))
			var blade_c := CapsuleMesh.new()
			blade_c.radius = 0.022
			blade_c.height = 0.78
			_add_mesh(piv, blade_c, mat_steel, Vector3(0.0, 0.34, 0.44), Vector3(44.0, 0.0, 0.0), Vector3(0.42, 1.0, 1.15))

		"merchant_scale":
			# Pazar tüccarı için iki kefeli pirinç terazi
			var post_s := CylinderMesh.new()
			post_s.top_radius = 0.015
			post_s.bottom_radius = 0.015
			post_s.height = 0.30
			_add_mesh(piv, post_s, mat_metal, Vector3(0.0, 0.14, 0.14))
			var beam_s := CylinderMesh.new()
			beam_s.top_radius = 0.012
			beam_s.bottom_radius = 0.012
			beam_s.height = 0.36
			_add_mesh(piv, beam_s, mat_metal, Vector3(0.0, 0.28, 0.14), Vector3(0.0, 0.0, 90.0))
			for px in [-0.16, 0.16]:
				var pan := CylinderMesh.new()
				pan.top_radius = 0.075
				pan.bottom_radius = 0.055
				pan.height = 0.03
				_add_mesh(piv, pan, mat_metal, Vector3(px, 0.12, 0.14))

		"digital_moisture_meter":
			# Onarıcı tarım mühendisi için ekranlı dijital toprak nem ölçer cihazı (kürek değil!)
			var meter_box := BoxMesh.new()
			meter_box.size = Vector3(0.14, 0.22, 0.05)
			_add_mesh(piv, meter_box, make_mat(Color(0.14, 0.20, 0.28), 0.35), Vector3(0.0, 0.08, 0.14), Vector3(-25.0, 0.0, 0.0))
			var lcd := BoxMesh.new()
			lcd.size = Vector3(0.10, 0.10, 0.055)
			_add_mesh(piv, lcd, make_mat(Color(0.20, 0.92, 0.62), 0.2, 0.1, 0.8), Vector3(0.0, 0.11, 0.145), Vector3(-25.0, 0.0, 0.0))
			for pr in [-0.035, 0.035]:
				var pin := CylinderMesh.new()
				pin.top_radius = 0.008
				pin.bottom_radius = 0.005
				pin.height = 0.32
				_add_mesh(piv, pin, mat_steel, Vector3(pr, -0.14, 0.22), Vector3(-25.0, 0.0, 0.0))

		"salinity_flask":
			# Deniz suyu arıtma uzmanı için şeffaf mavi arıtılmış su numune şişesi ve sensör
			var flask := CylinderMesh.new()
			flask.top_radius = 0.045
			flask.bottom_radius = 0.085
			flask.height = 0.26
			_add_mesh(piv, flask, make_mat(Color(0.18, 0.78, 0.98), 0.15, 0.1, 0.5), Vector3(0.0, 0.08, 0.15))

		"rescue_radio":
			# Modern afet ve su güvenliği uzmanı için antenli saha telsizi
			var r_body := BoxMesh.new()
			r_body.size = Vector3(0.09, 0.18, 0.05)
			_add_mesh(piv, r_body, make_mat(Color(0.12, 0.14, 0.16), 0.4), Vector3(0.0, 0.06, 0.12))
			var ant := CylinderMesh.new()
			ant.top_radius = 0.005
			ant.bottom_radius = 0.008
			ant.height = 0.22
			_add_mesh(piv, ant, make_mat(Color(0.10, 0.10, 0.12), 0.4), Vector3(0.025, 0.24, 0.12))
		"hammer":
			var h_shaft := CylinderMesh.new()
			h_shaft.top_radius = 0.022
			h_shaft.bottom_radius = 0.022
			h_shaft.height = 0.52
			_add_mesh(piv, h_shaft, mat_wood, Vector3(0.0, 0.14, 0.08), Vector3(65.0, 0.0, 0.0))
			var h_head := BoxMesh.new()
			h_head.size = Vector3(0.14, 0.11, 0.25)
			_add_mesh(piv, h_head, mat_metal, Vector3(0.0, 0.25, 0.28), Vector3(65.0, 0.0, 0.0))
		"lituus":
			var l_shaft := CylinderMesh.new()
			l_shaft.top_radius = 0.025
			l_shaft.bottom_radius = 0.022
			l_shaft.height = 1.48
			_add_mesh(piv, l_shaft, mat_wood, Vector3(0.0, 0.34, 0.06))
			var collar := CylinderMesh.new()
			collar.top_radius = 0.034
			collar.bottom_radius = 0.034
			collar.height = 0.14
			_add_mesh(piv, collar, mat_metal, Vector3(0.0, 0.92, 0.06))
			var hook := TorusMesh.new()
			hook.inner_radius = 0.085
			hook.outer_radius = 0.125
			_add_mesh(piv, hook, mat_metal, Vector3(0.0, 1.08, 0.12), Vector3(0.0, 90.0, 90.0))
		"spear":
			var s_shaft := CylinderMesh.new()
			s_shaft.top_radius = 0.022
			s_shaft.bottom_radius = 0.022
			s_shaft.height = 1.75
			_add_mesh(piv, s_shaft, mat_wood, Vector3(0.0, 0.42, 0.05))
			var tip := CylinderMesh.new()
			tip.top_radius = 0.003
			tip.bottom_radius = 0.038
			tip.height = 0.28
			_add_mesh(piv, tip, mat_metal, Vector3(0.0, 1.40, 0.05))
		"sickle":
			var handle := CylinderMesh.new()
			handle.top_radius = 0.02
			handle.bottom_radius = 0.02
			handle.height = 0.25
			_add_mesh(piv, handle, mat_wood, Vector3(0.0, 0.04, 0.10), Vector3(70.0, 0.0, 0.0))
			var blade := TorusMesh.new()
			blade.inner_radius = 0.12
			blade.outer_radius = 0.155
			_add_mesh(piv, blade, mat_metal, Vector3(0.0, 0.10, 0.26), Vector3(90.0, 0.0, 0.0))
		"chalice":
			var cup := CylinderMesh.new()
			cup.top_radius = 0.09
			cup.bottom_radius = 0.04
			cup.height = 0.20
			_add_mesh(piv, cup, mat_trim, Vector3(0.0, 0.10, 0.12))
		"amphora_carry":
			var jar := SphereMesh.new()
			jar.radius = 0.14
			jar.height = 0.34
			_add_mesh(piv, jar, mat_clay, Vector3(0.0, 0.04, 0.15))
		"basket_carry":
			var bsk := CylinderMesh.new()
			bsk.top_radius = 0.16
			bsk.bottom_radius = 0.12
			bsk.height = 0.22
			_add_mesh(piv, bsk, make_mat(Color(0.76, 0.62, 0.34), 0.85), Vector3(0.0, 0.02, 0.16))
		"scroll", "wheat_sheaf":
			var roll := CylinderMesh.new()
			roll.top_radius = 0.055
			roll.bottom_radius = 0.055
			roll.height = 0.36
			var col := Color(0.93, 0.87, 0.70) if prop_type == "scroll" else Color(0.92, 0.76, 0.22)
			_add_mesh(piv, roll, make_mat(col, 0.7), Vector3(0.0, 0.04, 0.12), Vector3(0.0, 0.0, 90.0))
		"astrolabe":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.11
			ring.outer_radius = 0.145
			_add_mesh(piv, ring, mat_metal, Vector3(0.0, 0.08, 0.16), Vector3(90.0, 0.0, 0.0))
		"shovel", "sensor_probe":
			var rod := CylinderMesh.new()
			rod.top_radius = 0.018
			rod.bottom_radius = 0.018
			rod.height = 1.25
			_add_mesh(piv, rod, mat_wood if prop_type == "shovel" else mat_steel, Vector3(0.0, 0.22, 0.06))
			var pad := BoxMesh.new()
			pad.size = Vector3(0.18, 0.22, 0.03)
			_add_mesh(piv, pad, mat_steel, Vector3(0.0, -0.36, 0.06))
		"wrench":
			var w_bar := BoxMesh.new()
			w_bar.size = Vector3(0.05, 0.48, 0.04)
			_add_mesh(piv, w_bar, mat_steel, Vector3(0.0, 0.16, 0.10), Vector3(50.0, 0.0, 0.0))
			var w_jaw := BoxMesh.new()
			w_jaw.size = Vector3(0.15, 0.10, 0.06)
			_add_mesh(piv, w_jaw, mat_steel, Vector3(0.0, 0.32, 0.28), Vector3(50.0, 0.0, 0.0))
		"ledger", "tablet":
			var book := BoxMesh.new()
			book.size = Vector3(0.24, 0.30, 0.04)
			var is_tab := prop_type == "tablet"
			var bmat := make_mat(Color(0.14, 0.72, 0.94) if is_tab else Color(0.54, 0.14, 0.14), 0.3, 0.2, 0.45 if is_tab else 0.0)
			_add_mesh(piv, book, bmat, Vector3(0.0, 0.06, 0.14), Vector3(-35.0, 0.0, 0.0))


static func animate_rig(rig: Node3D, t: float, move_amount: float) -> void:
	if rig == null:
		return
	var l_leg := rig.get_node_or_null("LeftLegPivot") as Node3D
	var r_leg := rig.get_node_or_null("RightLegPivot") as Node3D
	var torso := rig.get_node_or_null("TorsoNode") as Node3D
	if torso == null:
		return
	var l_arm := torso.get_node_or_null("LeftArmPivot") as Node3D
	var r_arm := torso.get_node_or_null("RightArmPivot") as Node3D
	var head := torso.get_node_or_null("HeadNode") as Node3D

	if move_amount > 0.05:
		var swing := sin(t * 9.2) * 0.56 * clampf(move_amount, 0.0, 1.3)
		if l_leg:
			l_leg.rotation.x = swing
		if r_leg:
			r_leg.rotation.x = -swing
		if l_arm:
			l_arm.rotation.x = -swing * 0.72
		if r_arm:
			r_arm.rotation.x = swing * 0.52 - 0.22
		torso.position.y = 1.07 + absf(sin(t * 9.2)) * 0.042
		torso.rotation.z = sin(t * 9.2) * 0.03
	else:
		if l_leg:
			l_leg.rotation.x = lerpf(l_leg.rotation.x, 0.0, 0.15)
		if r_leg:
			r_leg.rotation.x = lerpf(r_leg.rotation.x, 0.0, 0.15)
		if l_arm:
			l_arm.rotation.x = sin(t * 2.0) * 0.05
		if r_arm:
			r_arm.rotation.x = -0.24 + cos(t * 2.0) * 0.05
		torso.position.y = 1.07 + sin(t * 2.2) * 0.02
		torso.rotation.z = lerpf(torso.rotation.z, 0.0, 0.15)
		if head:
			head.rotation.y = sin(t * 1.1) * 0.14
