class_name NPC3D
extends StaticBody3D

## Dönem Kıyafetli Sabit ve Köy İçinde Yürüyen Hareketli NPC Sistemi
## Karakterlerin üzerinde kalıcı yazı kalabalığı yoktur; konuşma balonları ve sağ tık menüsüyle çalışır.

var npc_id: String = ""
var npc_name: String = ""
var role_title: String = ""
var costume_style: String = "antiquity_farmer"
var bio_note: String = ""
var ambient_lines: Array = []

var is_quest_target: bool = false
var is_ambient: bool = false
var is_hovered: bool = false

# Hareketli köylü (devriye / yürüyüş rotası) özellikleri
var waypoints: Array[Vector3] = []
var current_wp_idx: int = 0
var walk_speed: float = 2.15
var wait_timer: float = 0.0
var terrain_theme: String = "hittite_palace"
var is_talking_pause: bool = false

var rig: Node3D
var quest_marker: MeshInstance3D
var quest_ring: MeshInstance3D
var hover_ring: MeshInstance3D
var anim_time: float = 0.0
var bubble_cooldown: float = 0.0
var leg_time: float = 0.0
var dist_budget: float = 60.0
var avoid_dir: Vector3 = Vector3.ZERO
var avoid_timer: float = 0.0
var avoid_side: float = 1.0


func setup(id_str: String, data: Dictionary, ambient_only: bool = false, theme_id: String = "hittite_palace") -> void:
	npc_id = id_str
	npc_name = data.get("name", "Köylü")
	role_title = data.get("role_title", "Köy Sakini")
	costume_style = data.get("costume_style", "antiquity_farmer")
	bio_note = data.get("bio_note", "Kuraklık günlerinde yerleşimde yaşam mücadelesi veren dönem insanı.")
	ambient_lines = data.get("lines", [
		"Toprak suya hasret kaldı, umudumuz senin çabanda...",
		"Sarnıçları ve tohumları korursak bu kışı da çıkarırız."
	])
	terrain_theme = theme_id
	position = data.get("pos", Vector3.ZERO)
	position.y = WorldBuilder3D.sample_height(position.x, position.z, terrain_theme)
	is_ambient = ambient_only
	anim_time = float(absi(hash(npc_id)) % 100) * 0.17
	bubble_cooldown = 2.0 + float(absi(hash(npc_id)) % 7)

	var raw_wps: Array = data.get("waypoints", [])
	waypoints.clear()
	for wp in raw_wps:
		if wp is Vector3:
			var v := wp as Vector3
			v.y = WorldBuilder3D.sample_height(v.x, v.z, terrain_theme)
			waypoints.append(v)
	walk_speed = float(data.get("walk_speed", 2.05))

	# Fare tıklama ve fizik kapsülü
	input_ray_pickable = true
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.46
	cap.height = 1.95
	col.shape = cap
	col.position = Vector3(0.0, 0.96, 0.0)
	add_child(col)

	rig = CharacterMeshBuilder.build_character(costume_style, look_id())
	rig.rotation.y = deg_to_rad(float(data.get("yaw", 0.0)))
	add_child(rig)

	# Zarif bronz-altın üzerine gelme (hover) halkası
	hover_ring = MeshInstance3D.new()
	var h_torus := TorusMesh.new()
	h_torus.inner_radius = 0.56
	h_torus.outer_radius = 0.64
	hover_ring.mesh = h_torus
	hover_ring.material_override = CharacterMeshBuilder.make_mat(Color(0.88, 0.76, 0.44), 0.35, 0.35, 0.45)
	hover_ring.position = Vector3(0.0, 0.04, 0.0)
	hover_ring.visible = false
	add_child(hover_ring)

	if not is_ambient:
		quest_marker = MeshInstance3D.new()
		var drop := PrismMesh.new()
		drop.size = Vector3(0.24, 0.32, 0.24)
		quest_marker.mesh = drop
		quest_marker.rotation_degrees = Vector3(180.0, 0.0, 0.0)
		quest_marker.material_override = CharacterMeshBuilder.make_mat(Color(0.92, 0.74, 0.26), 0.28, 0.45, 0.75)
		quest_marker.position = Vector3(0.0, 2.46, 0.0)
		quest_marker.visible = false
		add_child(quest_marker)

		quest_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.68
		torus.outer_radius = 0.78
		quest_ring.mesh = torus
		quest_ring.material_override = CharacterMeshBuilder.make_mat(Color(0.92, 0.74, 0.26), 0.32, 0.35, 0.55)
		quest_ring.position = Vector3(0.0, 0.04, 0.0)
		quest_ring.visible = false
		add_child(quest_ring)


## Kişinin görünüş numarası (pazar penceresindeki model de aynı kişiyi gösterir)
func look_id() -> int:
	return hash(npc_name)


func set_quest_highlight(active: bool) -> void:
	is_quest_target = active
	if quest_marker:
		quest_marker.visible = active
	if quest_ring:
		quest_ring.visible = active


func set_hovered(hov: bool) -> void:
	is_hovered = hov
	if hover_ring:
		hover_ring.visible = hov and not is_quest_target


func get_random_ambient_line() -> String:
	if ambient_lines.is_empty():
		return "Kuraklığı dayanışmayla aşacağız."
	var idx := absi(int(anim_time * 10.0) + hash(npc_id)) % ambient_lines.size()
	return str(ambient_lines[idx])


func get_head_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 2.28, 0.0)


func _process(delta: float) -> void:
	anim_time += delta
	if bubble_cooldown > 0.0:
		bubble_cooldown -= delta

	var moving_ratio := 0.0

	# Köy içinde yürüyen hareketli NPC davranışı
	if waypoints.size() >= 2 and not is_talking_pause:
		if wait_timer > 0.0:
			wait_timer -= delta
		else:
			var target_wp: Vector3 = waypoints[current_wp_idx]
			var to_wp := target_wp - position
			to_wp.y = 0.0
			var dist := to_wp.length()
			if dist < 0.35:
				leg_time = 0.0
				current_wp_idx = (current_wp_idx + 1) % waypoints.size()
				wait_timer = 1.8 + float((current_wp_idx + absi(hash(npc_id))) % 3) * 0.9
			else:
				var dir := _avoid_obstacles(to_wp / dist, delta)
				leg_time += delta
				if leg_time > dist_budget or (dir == Vector3.ZERO and dist < 3.0):
					# Durak bir engelin içinde kaldıysa sıradakine geç
					leg_time = 0.0
					current_wp_idx = (current_wp_idx + 1) % waypoints.size()
				position.x += dir.x * walk_speed * delta
				position.z += dir.z * walk_speed * delta
				position.y = WorldBuilder3D.sample_height(position.x, position.z, terrain_theme)
				moving_ratio = 0.85 if dir != Vector3.ZERO else 0.0
				if rig and dir != Vector3.ZERO:
					var target_yaw := atan2(dir.x, dir.z)
					rig.rotation.y = lerp_angle(rig.rotation.y, target_yaw, 7.5 * delta)

	CharacterMeshBuilder.animate_rig(rig, anim_time, moving_ratio)

	if is_quest_target and quest_marker and quest_ring:
		quest_marker.position.y = 2.48 + sin(anim_time * 3.8) * 0.11
		var pulse := 1.0 + sin(anim_time * 3.8) * 0.07
		quest_ring.scale = Vector3(pulse, 1.0, pulse)


## Duvar ve ağaçların içinden geçmemek için önünü yoklar; doluysa en yakın boş yöne sapar.
func _avoid_obstacles(want: Vector3, delta: float) -> Vector3:
	avoid_timer -= delta
	if avoid_timer > 0.0:
		return avoid_dir
	avoid_timer = 0.15
	for deg in [0.0, 30.0, 60.0, 90.0, 120.0, 150.0]:
		for side in [avoid_side, -avoid_side]:
			var d := want.rotated(Vector3.UP, deg_to_rad(deg * side))
			if _is_way_clear(d):
				avoid_side = side
				avoid_dir = d
				if deg >= 60.0:
					avoid_timer = 0.6
				return d
	avoid_dir = Vector3.ZERO
	return avoid_dir


func _is_way_clear(dir: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var side := Vector3(-dir.z, 0.0, dir.x) * 0.4
	for off in [Vector3.ZERO, side, -side]:
		var from: Vector3 = global_position + Vector3(0.0, 0.8, 0.0) + off
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 1.5, 1 | 4, [get_rid()])
		if not space.intersect_ray(q).is_empty():
			return false
	return true


func face_towards(target_pos: Vector3) -> void:
	var dir := target_pos - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.01 and rig:
		var target_yaw := atan2(dir.x, dir.z)
		rig.rotation.y = lerp_angle(rig.rotation.y, target_yaw, 0.14)
