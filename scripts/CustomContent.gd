extends RefCounted

## Test Ekranında eklenen nesne, yapı ve NPC'lerin kataloğu, kaydı ve 3D kurulumu.
## Hem Test Ekranı hem asıl oyun (WorldController) aynı dosyayı buradan yükler.
## Not: class_name bilerek yok; oyun .bat ile açıldığında editör sınıf önbelleğine ihtiyaç duymasın diye preload edilir.

const RealisticShaders = preload("res://scripts/RealisticShaders.gd")
const CityArchitect3D = preload("res://scripts/CityArchitect3D.gd")

const DATA_PATH := "res://data/ozel_eklemeler.json"

## Bu yapı türleri oyunda gerçekten çalışır (sandık açılır, balık tutulur...). Değer: WorldController eylem kimliği.
const FUNCTIONAL_ACTIONS := {
	"home_chest": "home_chest",
	"market_stall": "player_market_stall",
	"fishing_spot": "fishing_spot",
	"farm_plot_station": "farm_plot_station",
	"production_bench": "production_bench"
}

const CATALOG := [
	{"title": "Doğa", "items": [
		["doga:agac", "Zeytin Ağacı"], ["doga:selvi", "Selvi"],
		["doga:kuru_agac", "Kurumuş Ağaç"], ["doga:cali", "Çalı"], ["doga:kaya", "Kaya"]
	]},
	{"title": "Eşya ve Bina", "items": [
		["nesne:ev", "Ev"], ["nesne:kuyu", "Su Kuyusu"], ["nesne:amfora", "Amforalar"],
		["nesne:cuval", "Tahıl Çuvalları"], ["nesne:duvar", "Taş Duvar"], ["nesne:ates", "Ateş"]
	]},
	{"title": "İnsanlar", "items": [
		["npc:villager_water_carrier", "Su Taşıyıcı"], ["npc:villager_merchant", "Tüccar"], ["npc:villager_artisan", "Zanaatkâr"],
		["npc:antiquity_farmer", "İlk Çağ Çiftçisi"], ["npc:antiquity_priest", "İlk Çağ Rahibi"], ["npc:antiquity_warrior", "İlk Çağ Muhafızı"],
		["npc:medieval_farmer", "Orta Çağ Çiftçisi"], ["npc:medieval_priest", "Orta Çağ Alimi"], ["npc:medieval_warrior", "Orta Çağ Muhafızı"],
		["npc:early_modern_farmer", "Yeni Çağ Çiftçisi"], ["npc:early_modern_priest", "Yeni Çağ Alimi"], ["npc:early_modern_warrior", "Yeni Çağ Muhafızı"],
		["npc:modern_farmer", "Modern Çiftçi"], ["npc:modern_priest", "Modern Danışman"], ["npc:modern_warrior", "Modern Görevli"]
	]},
	{"title": "Çalışan Yapılar", "items": [
		["yapi:home_chest", "Ev Sandığı"], ["yapi:market_stall", "Pazar Tezgâhı"], ["yapi:fishing_spot", "Balık İskelesi"],
		["yapi:farm_plot_station", "Tarla Noktası"], ["yapi:production_bench", "Üretim Tezgâhı"]
	]},
	{"title": "Dönem Yapıları", "items": [
		["yapi:central_sluice", "Su Sarnıcı"], ["yapi:ionian_harbor_work", "İyon Limanı"], ["yapi:urartu_quarry_canal", "Urartu Kanalı"],
		["yapi:hittite_palace_silo", "Hitit Silosu"], ["yapi:seljuk_qanat_work", "Selçuklu Kanatı"], ["yapi:maya_pyramid_chultun", "Maya Sarnıcı"],
		["yapi:qanat_noria", "Endülüs Su Dolabı"], ["yapi:ottoman_granary_divan", "Osmanlı Ambarı"], ["yapi:anatolian_seed_well", "Tohum Kuyusu"],
		["yapi:granary_pump", "Buharlı Pompa"], ["yapi:modern_dam_control", "Baraj Kontrol"], ["yapi:biofarm_greenhouse", "Sera"],
		["yapi:modern_desal_plant", "Arıtma Tesisi"]
	]}
]


# =============================================================================
# KATALOG VE KAYIT
# =============================================================================
static func get_type_label(type: String) -> String:
	for cat in CATALOG:
		for it in cat["items"]:
			if it[0] == type:
				return it[1]
	return type


static func is_npc(type: String) -> bool:
	return type.begins_with("npc:")


## Oyunda tıklanabilen ve metni gösterilen türler (doğa ve eşyalar yalnızca görseldir).
static func has_text(type: String) -> bool:
	return is_npc(type) or type.begins_with("yapi:")


static func make_entry(id_str: String, type: String, x: float, z: float) -> Dictionary:
	var e := {"id": id_str, "type": type, "x": x, "z": z, "yaw": 0.0, "scale": 1.0, "name": get_type_label(type), "text": ""}
	if is_npc(type):
		e["text"] = "Kuraklığı dayanışmayla aşacağız."
		e["walk"] = false
	elif has_text(type):
		e["text"] = "%s." % get_type_label(type)
	return e


## Dosyayı okur: {karakter_id: [kayıt, ...]}. Dosya bozuksa null döner ki çağıran üzerine yazmasın.
static func load_all() -> Variant:
	if not FileAccess.file_exists(DATA_PATH):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(DATA_PATH)) != OK or not (json.data is Dictionary):
		push_warning("%s okunamadı (satır %d): %s" % [DATA_PATH, json.get_error_line(), json.get_error_message()])
		return null
	var out := {}
	for char_id in json.data:
		var list: Array = []
		if json.data[char_id] is Array:
			for raw in json.data[char_id]:
				if raw is Dictionary and raw.has("id") and raw.has("type"):
					list.append(raw)
		out[char_id] = list
	return out


static func save_all(data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DATA_PATH.get_base_dir()))
	var f := FileAccess.open(DATA_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t", false) + "\n")
	return true


# =============================================================================
# 3D KURULUM
# =============================================================================
static func spawn_for_character(parent: Node3D, char_id: String, theme_id: String, world_refs: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var data = load_all()
	if data == null:
		return out
	for entry in data.get(char_id, []):
		var node := spawn(parent, entry, theme_id, world_refs)
		if node:
			out.append(node)
	return out


static func spawn(parent: Node3D, entry: Dictionary, theme_id: String, world_refs: Dictionary) -> Node3D:
	var parts := str(entry["type"]).split(":")
	if parts.size() != 2:
		return null
	var kind := parts[0]
	var sub := parts[1]
	var id_str := str(entry["id"])
	var pos := Vector3(float(entry.get("x", 0.0)), 0.0, float(entry.get("z", 0.0)))
	var label := str(entry.get("name", ""))
	var text := str(entry.get("text", ""))
	var node: Node3D = null

	match kind:
		"npc":
			var cfg := {
				"name": label,
				"role_title": get_type_label(entry["type"]),
				"costume_style": sub,
				"bio_note": text,
				"lines": [text] if text != "" else [],
				"pos": pos
			}
			if bool(entry.get("walk", false)):
				cfg["waypoints"] = [pos, pos + Vector3(6, 0, 0), pos + Vector3(6, 0, 6), pos + Vector3(0, 0, 6)]
			var npc := NPC3D.new()
			parent.add_child(npc)
			npc.setup(id_str, cfg, true, theme_id)
			node = npc
		"yapi":
			var obj := Interactable3D.new()
			parent.add_child(obj)
			obj.setup(id_str, {"label": label, "desc": text, "type": sub, "pos": pos}, world_refs["mat_stone"], world_refs["mat_water"], theme_id)
			obj.action_id = FUNCTIONAL_ACTIONS.get(sub, id_str)
			node = obj
		"doga", "nesne":
			var body := StaticBody3D.new()
			parent.add_child(body)
			_build_prop(body, sub, theme_id, world_refs)
			node = body
		_:
			return null

	node.name = id_str
	node.set_meta("custom_id", id_str)
	apply_transform(node, entry, theme_id)
	return node


static func apply_transform(node: Node3D, entry: Dictionary, theme_id: String) -> void:
	var x := float(entry.get("x", 0.0))
	var z := float(entry.get("z", 0.0))
	node.position = Vector3(x, WorldBuilder3D.sample_height(x, z, theme_id), z)
	node.scale = Vector3.ONE * clampf(float(entry.get("scale", 1.0)), 0.2, 5.0)
	var yaw := deg_to_rad(float(entry.get("yaw", 0.0)))
	if node is NPC3D:
		# NPC'ler yürürken ve konuşurken yalnızca rig döner; kök düğüm dönmemeli.
		(node as NPC3D).rig.rotation.y = yaw
	else:
		node.rotation.y = yaw


static func _collider(body: Node3D, size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = Vector3(0.0, size.y * 0.5, 0.0)
	body.add_child(col)


static func _cyl(top: float, bottom: float, height: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	return m


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _sphere(radius: float, height: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = height
	return m


static func _build_prop(b: Node3D, kind: String, theme_id: String, world_refs: Dictionary) -> void:
	var mat_stone: Material = world_refs["mat_stone"]
	var mat_wood := RealisticShaders.get_wood_mat()
	var mat_bark := RealisticShaders.get_bark_mat()
	var mat_leaf := RealisticShaders.get_foliage_mat(Color(0.90, 0.94, 0.84), 0.72)
	var mat_clay := RealisticShaders.get_roof_mat(Color(0.90, 0.74, 0.62), 0.85)

	match kind:
		"agac":
			CharacterMeshBuilder._add_mesh(b, _cyl(0.25, 0.40, 2.7), mat_bark, Vector3(0.0, 1.35, 0.0))
			CharacterMeshBuilder._add_mesh(b, _sphere(1.3, 2.2), mat_leaf, Vector3(0.0, 3.8, 0.0), Vector3.ZERO, Vector3(1.38, 0.82, 1.35))
			CharacterMeshBuilder._add_mesh(b, _sphere(1.3, 2.2), mat_leaf, Vector3(-1.05, 3.35, 0.5))
			CharacterMeshBuilder._add_mesh(b, _sphere(1.3, 2.2), mat_leaf, Vector3(1.08, 3.38, -0.45))
			_collider(b, Vector3(0.9, 4.2, 0.9))
		"selvi":
			CharacterMeshBuilder._add_mesh(b, _cyl(0.11, 0.16, 1.2), mat_bark, Vector3(0.0, 0.6, 0.0))
			CharacterMeshBuilder._add_mesh(b, _cyl(0.15, 0.58, 3.6), RealisticShaders.get_foliage_mat(Color(0.68, 0.78, 0.64), 0.85), Vector3(0.0, 2.6, 0.0))
			_collider(b, Vector3(0.8, 4.4, 0.8))
		"kuru_agac":
			CharacterMeshBuilder._add_mesh(b, _cyl(0.14, 0.34, 3.0), mat_bark, Vector3(0.0, 1.5, 0.0))
			for i in range(5):
				var holder := Node3D.new()
				holder.position = Vector3(0.0, 1.9 + float(i) * 0.24, 0.0)
				holder.rotation = Vector3(0.0, TAU * 0.38 * float(i), 0.0)
				b.add_child(holder)
				CharacterMeshBuilder._add_mesh(holder, _cyl(0.03, 0.09, 1.5), mat_bark, Vector3(0.50, 0.48, 0.0), Vector3(0.0, 0.0, -48.0))
			_collider(b, Vector3(0.8, 3.2, 0.8))
		"cali":
			for p in [Vector3(0.0, 0.42, 0.0), Vector3(0.52, 0.32, 0.18), Vector3(-0.44, 0.30, -0.24)]:
				CharacterMeshBuilder._add_mesh(b, _sphere(0.52, 0.86), mat_leaf, p)
			_collider(b, Vector3(1.5, 0.9, 1.1))
		"kaya":
			for r in [[Vector3(0.0, 0.42, 0.0), Vector3(1.25, 0.85, 0.95), 18.0], [Vector3(0.80, 0.22, 0.42), Vector3(0.62, 0.50, 0.70), -30.0]]:
				var rock := _sphere(0.8, 1.4)
				rock.radial_segments = 7
				rock.rings = 4
				CharacterMeshBuilder._add_mesh(b, rock, mat_stone, r[0], Vector3(8.0, r[2], 6.0), r[1])
			_collider(b, Vector3(1.9, 1.1, 1.5))
		"ev":
			var layout: Dictionary = world_refs.get("layout", CityArchitect3D.get_city_layout(theme_id))
			WorldBuilder3D._build_themed_house_mesh(
				b, theme_id, mat_stone, mat_wood,
				RealisticShaders.get_plaster_mat(layout.get("wall_tint", Color(0.96, 0.93, 0.87)), 0.36),
				RealisticShaders.get_roof_mat(layout.get("roof_tint", Color(0.95, 0.88, 0.82)), 0.48)
			)
			_collider(b, Vector3(6.8, 4.0, 3.8))
		"kuyu":
			var rim := TorusMesh.new()
			rim.inner_radius = 0.72
			rim.outer_radius = 1.10
			for i in range(4):
				CharacterMeshBuilder._add_mesh(b, rim, mat_stone, Vector3(0.0, 0.14 + float(i) * 0.24, 0.0))
			CharacterMeshBuilder._add_mesh(b, _cyl(0.80, 0.80, 0.08), world_refs["mat_water"], Vector3(0.0, 0.62, 0.0))
			for px in [-1.0, 1.0]:
				CharacterMeshBuilder._add_mesh(b, _box(Vector3(0.14, 2.2, 0.14)), mat_wood, Vector3(px, 1.1, 0.0))
			CharacterMeshBuilder._add_mesh(b, _cyl(0.07, 0.07, 2.1), mat_wood, Vector3(0.0, 1.85, 0.0), Vector3(0.0, 0.0, 90.0))
			var roof := PrismMesh.new()
			roof.size = Vector3(1.7, 0.6, 2.6)
			CharacterMeshBuilder._add_mesh(b, roof, mat_clay, Vector3(0.0, 2.45, 0.0), Vector3(0.0, 90.0, 0.0))
			_collider(b, Vector3(2.2, 2.6, 2.2))
		"amfora":
			for p in [Vector3(0.0, 0.0, 0.0), Vector3(0.58, 0.0, 0.12), Vector3(0.26, 0.0, 0.54)]:
				CharacterMeshBuilder._add_mesh(b, _sphere(0.26, 0.78), mat_clay, p + Vector3(0.0, 0.38, 0.0))
				CharacterMeshBuilder._add_mesh(b, _cyl(0.13, 0.09, 0.26), mat_clay, p + Vector3(0.0, 0.84, 0.0))
			_collider(b, Vector3(1.3, 1.0, 1.2))
		"cuval":
			var mat_sack := RealisticShaders.get_cloth_mat(Color(0.78, 0.68, 0.50), 1.40)
			for p in [Vector3(-0.38, 0.30, 0.0), Vector3(0.38, 0.30, 0.0), Vector3(0.0, 0.82, 0.0)]:
				CharacterMeshBuilder._add_mesh(b, _sphere(0.42, 0.64), mat_sack, p, Vector3.ZERO, Vector3(1.0, 1.0, 1.3))
			_collider(b, Vector3(1.6, 1.1, 1.1))
		"duvar":
			CharacterMeshBuilder._add_mesh(b, _box(Vector3(5.0, 1.5, 0.5)), mat_stone, Vector3(0.0, 0.75, 0.0))
			CharacterMeshBuilder._add_mesh(b, _box(Vector3(5.2, 0.16, 0.66)), mat_stone, Vector3(0.0, 1.56, 0.0))
			_collider(b, Vector3(5.0, 1.6, 0.5))
		"ates":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.45
			ring.outer_radius = 0.75
			CharacterMeshBuilder._add_mesh(b, ring, mat_stone, Vector3(0.0, 0.08, 0.0))
			for i in range(3):
				CharacterMeshBuilder._add_mesh(b, _cyl(0.07, 0.08, 0.95), mat_bark, Vector3(0.0, 0.16, 0.0), Vector3(82.0, 60.0 * float(i), 0.0))
			CharacterMeshBuilder._add_mesh(b, _cyl(0.0, 0.28, 0.85), CharacterMeshBuilder.make_mat(Color(1.0, 0.48, 0.12), 0.9, 0.0, 2.4), Vector3(0.0, 0.55, 0.0))
			CharacterMeshBuilder._add_mesh(b, _cyl(0.0, 0.16, 0.55), CharacterMeshBuilder.make_mat(Color(1.0, 0.84, 0.34), 0.9, 0.0, 3.0), Vector3(0.14, 0.45, 0.12))
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.62, 0.28)
			light.light_energy = 2.2
			light.omni_range = 7.0
			light.position = Vector3(0.0, 1.1, 0.0)
			b.add_child(light)
			_collider(b, Vector3(1.5, 1.0, 1.5))
