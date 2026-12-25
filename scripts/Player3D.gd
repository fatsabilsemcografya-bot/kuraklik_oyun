class_name Player3D
extends CharacterBody3D

## 3D Kontrol Edilebilir Oyuncu Karakteri
## Hem WASD Klavye Hareketi hem Sol Tıkla (Point & Click) Yürüme/Etkileşim hem de Sağ Tık Bağlam Menüsü destekler.

signal interaction_requested(target_node: Node3D)
signal right_click_requested(target_node: Node3D, screen_pos: Vector2, world_pos: Vector3)
signal hovered_entity_changed(entity: Node3D)
signal nearby_target_changed(prompt_text: String, can_interact: bool)

var walk_speed: float = 8.4
var sprint_multiplier: float = 1.65
var jump_velocity: float = 6.4
var gravity_accel: float = 20.0
var controls_locked: bool = false
var terrain_theme: String = "hittite_palace"
var city_bounds_limit: float = 112.0

var rig: Node3D
var camera_pivot: Node3D
var camera_pitch_pivot: Node3D
var spring_arm: SpringArm3D
var camera_3d: Camera3D
var compass_pivot: Node3D
var compass_arrow: MeshInstance3D
var foot_dust: GPUParticles3D

# Sol tık hedef halkası (dünya koordinatında)
var click_marker: Node3D
var click_ring_mesh: MeshInstance3D
var click_marker_timer: float = 0.0

# Tıklamayla yürüme (Point & Click) durumu
var has_click_destination: bool = false
var paths: RefCounted # CityPaths; yoksa düz yürünür
var route: Array[Vector3] = []
var route_goal: Vector3 = Vector3.INF
var click_destination: Vector3 = Vector3.ZERO
var pending_interact_target: Node3D = null
var stuck_timer: float = 0.0
var detour_dir: Vector3 = Vector3.ZERO # Engele çarpınca çevresinden dolaşma yönü
var detour_timer: float = 0.0
var detour_side: float = 0.0
var last_pos_check: Vector3 = Vector3.ZERO

# Sağ tık sürükleme vs sağ tık menü ayrımı
var rmb_pressed: bool = false
var rmb_press_pos: Vector2 = Vector2.ZERO
var rmb_dragged: bool = false

var hovered_node: Node3D = null
var hover_ray_timer: float = 0.0
var last_mouse_pos: Vector2 = Vector2.ZERO
var mouse_moved_since_ray: bool = false

var cam_yaw: float = 0.0
var cam_pitch: float = -24.0
var cam_distance: float = 10.2
var target_cam_yaw: float = 0.0
var target_cam_pitch: float = -24.0
var target_cam_distance: float = 10.2
var anim_time: float = 0.0

var interact_candidates: Array[Node3D] = []
var current_nearest_target: Node3D = null
var active_quest_target_pos: Vector3 = Vector3.ZERO
var has_quest_target: bool = false


func setup_player(char_data: Dictionary, theme_id: String = "hittite_palace") -> void:
	walk_speed = float(char_data.get("speed", 7.2)) * 1.44
	terrain_theme = theme_id
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(48.0)
	collision_layer = 2
	collision_mask = 1 | 4 # 4: ağaç, sütun, tezgâh gibi küçük engeller (bkz. ObstacleBuilder)
	var style: String = char_data.get("costume_style", "hittite_ruler")

	if rig:
		rig.queue_free()

	if get_node_or_null("PlayerCollision") == null:
		var col := CollisionShape3D.new()
		col.name = "PlayerCollision"
		var cap := CapsuleShape3D.new()
		cap.radius = 0.38
		cap.height = 1.80
		col.shape = cap
		col.position = Vector3(0.0, 0.90, 0.0)
		add_child(col)

	rig = CharacterMeshBuilder.build_character(style)
	add_child(rig)

	_setup_camera_and_compass()


func _setup_camera_and_compass() -> void:
	if camera_pivot == null:
		camera_pivot = Node3D.new()
		camera_pivot.name = "CameraPivot"
		camera_pivot.position = Vector3(0.0, 1.55, 0.0)
		add_child(camera_pivot)

		camera_pitch_pivot = Node3D.new()
		camera_pitch_pivot.name = "CameraPitchPivot"
		camera_pivot.add_child(camera_pitch_pivot)

		spring_arm = SpringArm3D.new()
		spring_arm.name = "CameraSpringArm"
		var sph := SphereShape3D.new()
		sph.radius = 0.35
		spring_arm.shape = sph
		spring_arm.spring_length = cam_distance
		spring_arm.margin = 0.25
		spring_arm.collision_mask = 1
		spring_arm.add_excluded_object(get_rid())
		camera_pitch_pivot.add_child(spring_arm)

		camera_3d = Camera3D.new()
		camera_3d.name = "PlayerCamera3D"
		camera_3d.fov = 56.0
		camera_3d.far = 260.0
		camera_3d.current = true
		spring_arm.add_child(camera_3d)

	if foot_dust == null:
		foot_dust = GPUParticles3D.new()
		foot_dust.name = "FootstepDust"
		foot_dust.amount = 18
		foot_dust.lifetime = 0.65
		foot_dust.emitting = false
		foot_dust.position = Vector3(0.0, 0.12, 0.0)
		var dmat := ParticleProcessMaterial.new()
		dmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		dmat.emission_sphere_radius = 0.24
		dmat.gravity = Vector3(0.0, 0.55, 0.0)
		dmat.initial_velocity_min = 0.3
		dmat.initial_velocity_max = 0.9
		dmat.scale_min = 0.08
		dmat.scale_max = 0.22
		dmat.color = Color(0.84, 0.74, 0.56, 0.42)
		foot_dust.process_material = dmat
		var dmesh := SphereMesh.new()
		dmesh.radius = 0.14
		dmesh.height = 0.28
		dmesh.radial_segments = 6
		dmesh.rings = 4
		var dsm := StandardMaterial3D.new()
		dsm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dsm.albedo_color = Color(0.82, 0.72, 0.54, 0.35)
		dsm.roughness = 1.0
		dmesh.material = dsm
		foot_dust.draw_pass_1 = dmesh
		add_child(foot_dust)

	if compass_pivot == null:
		compass_pivot = Node3D.new()
		compass_pivot.name = "CompassPivot"
		compass_pivot.position = Vector3(0.0, 0.08, 0.0)
		add_child(compass_pivot)

		var dark_base := MeshInstance3D.new()
		var base_torus := TorusMesh.new()
		base_torus.inner_radius = 0.48
		base_torus.outer_radius = 0.66
		dark_base.mesh = base_torus
		var dark_mat := StandardMaterial3D.new()
		dark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark_mat.albedo_color = Color(0.04, 0.05, 0.08, 0.78)
		dark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dark_base.material_override = dark_mat
		compass_pivot.add_child(dark_base)

		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.50
		torus.outer_radius = 0.56
		ring.mesh = torus
		ring.position = Vector3(0.0, 0.02, 0.0)
		ring.material_override = CharacterMeshBuilder.make_mat(Color(0.84, 0.68, 0.32), 0.35, 0.45, 0.45)
		compass_pivot.add_child(ring)

		compass_arrow = MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.24, 0.36, 0.08)
		compass_arrow.mesh = prism
		compass_arrow.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		compass_arrow.position = Vector3(0.0, 0.06, 0.86)
		compass_arrow.material_override = CharacterMeshBuilder.make_mat(Color(0.96, 0.78, 0.32), 0.30, 0.40, 0.75)
		compass_pivot.add_child(compass_arrow)

	if click_marker == null and get_parent() != null:
		click_marker = Node3D.new()
		click_marker.name = "ClickDestinationMarker"
		click_marker.top_level = true
		click_marker.visible = false
		add_child(click_marker)

		click_ring_mesh = MeshInstance3D.new()
		var c_torus := TorusMesh.new()
		c_torus.inner_radius = 0.32
		c_torus.outer_radius = 0.40
		click_ring_mesh.mesh = c_torus
		click_ring_mesh.material_override = CharacterMeshBuilder.make_mat(Color(0.92, 0.78, 0.42), 0.30, 0.35, 0.65)
		click_marker.add_child(click_ring_mesh)

	_update_camera_transform()


func _update_camera_transform() -> void:
	if camera_pivot == null or camera_pitch_pivot == null or spring_arm == null:
		return
	camera_pivot.rotation.y = cam_yaw
	camera_pitch_pivot.rotation.x = deg_to_rad(cam_pitch)
	spring_arm.spring_length = cam_distance


func set_interact_candidates(nodes: Array[Node3D]) -> void:
	interact_candidates = nodes


func set_quest_compass_target(world_pos: Vector3, enabled: bool) -> void:
	active_quest_target_pos = world_pos
	has_quest_target = enabled
	if compass_arrow:
		compass_arrow.visible = enabled


func command_walk_to_point(world_pos: Vector3, target_entity: Node3D = null) -> void:
	click_destination = world_pos
	has_click_destination = true
	route_goal = Vector3.INF # yol yeniden hesaplansın
	stuck_timer = 0.0
	pending_interact_target = target_entity
	if click_marker and target_entity == null:
		click_marker.global_position = world_pos + Vector3(0.0, 0.08, 0.0)
		click_marker.visible = true
		click_marker_timer = 1.6


func cancel_click_navigation() -> void:
	has_click_destination = false
	pending_interact_target = null
	if click_marker:
		click_marker.visible = false


func _raycast_screen_pos(screen_pos: Vector2) -> Dictionary:
	if camera_3d == null or not is_inside_tree():
		return {}
	var space := get_world_3d().direct_space_state
	var from := camera_3d.project_ray_origin(screen_pos)
	var to := from + camera_3d.project_ray_normal(screen_pos) * 340.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1 | 2
	return space.intersect_ray(query)


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked:
		return

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if rmb_pressed:
			if mm.position.distance_to(rmb_press_pos) > 7.0:
				rmb_dragged = true
			if rmb_dragged:
				target_cam_yaw -= mm.relative.x * 0.0055
				target_cam_pitch = clampf(target_cam_pitch - mm.relative.y * 0.20, -54.0, -10.0)
		else:
			last_mouse_pos = mm.position
			mouse_moved_since_ray = true

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			target_cam_distance = clampf(target_cam_distance - 1.4, 4.5, 38.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			target_cam_distance = clampf(target_cam_distance + 1.4, 4.5, 38.0)

		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var hit := _raycast_screen_pos(mb.position)
			if not hit.is_empty():
				var collider: Object = hit.get("collider")
				var hit_pos: Vector3 = hit.get("position", Vector3.ZERO)
				if collider is NPC3D or collider is Interactable3D:
					var ent := collider as Node3D
					if global_position.distance_to(ent.global_position) <= 3.35:
						cancel_click_navigation()
						interaction_requested.emit(ent)
					else:
						command_walk_to_point(ent.global_position, ent)
				else:
					command_walk_to_point(hit_pos, null)

		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				rmb_pressed = true
				rmb_press_pos = mb.position
				rmb_dragged = false
			else:
				var was_click := rmb_pressed and not rmb_dragged
				rmb_pressed = false
				if was_click:
					var r_hit := _raycast_screen_pos(mb.position)
					if not r_hit.is_empty():
						var r_col: Object = r_hit.get("collider")
						var r_pos: Vector3 = r_hit.get("position", Vector3.ZERO)
						if r_col is NPC3D or r_col is Interactable3D:
							right_click_requested.emit(r_col as Node3D, mb.position, r_pos)
						else:
							right_click_requested.emit(null, mb.position, r_pos)

	if event.is_action_pressed("interact"):
		try_interact()


func _update_mouse_hover(screen_pos: Vector2) -> void:
	var hit := _raycast_screen_pos(screen_pos)
	var new_hov: Node3D = null
	if not hit.is_empty():
		var col: Object = hit.get("collider")
		if col is NPC3D or col is Interactable3D:
			new_hov = col as Node3D

	if new_hov != hovered_node:
		if is_instance_valid(hovered_node):
			if hovered_node is NPC3D:
				(hovered_node as NPC3D).set_hovered(false)
			elif hovered_node is Interactable3D:
				(hovered_node as Interactable3D).set_hovered(false)
		hovered_node = new_hov
		if is_instance_valid(hovered_node):
			if hovered_node is NPC3D:
				(hovered_node as NPC3D).set_hovered(true)
			elif hovered_node is Interactable3D:
				(hovered_node as Interactable3D).set_hovered(true)
		hovered_entity_changed.emit(hovered_node)


func try_interact() -> void:
	if controls_locked:
		return
	if current_nearest_target != null:
		interaction_requested.emit(current_nearest_target)


func _physics_process(delta: float) -> void:
	anim_time += delta

	if mouse_moved_since_ray:
		hover_ray_timer -= delta
		if hover_ray_timer <= 0.0:
			hover_ray_timer = 0.075
			mouse_moved_since_ray = false
			_update_mouse_hover(last_mouse_pos)

	if click_marker and click_marker.visible:
		click_marker_timer -= delta
		var s := 0.75 + sin(anim_time * 7.0) * 0.18
		click_ring_mesh.scale = Vector3(s, 1.0, s)
		if not has_click_destination or click_marker_timer <= 0.0:
			click_marker.visible = false

	if not is_on_floor():
		velocity.y -= gravity_accel * delta
	elif not controls_locked and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	if not controls_locked:
		if Input.is_action_pressed("cam_left"):
			target_cam_yaw += 2.05 * delta
		if Input.is_action_pressed("cam_right"):
			target_cam_yaw -= 2.05 * delta

		var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var is_sprinting := Input.is_action_pressed("sprint")
		var cur_speed := walk_speed * (sprint_multiplier if is_sprinting else 1.0)
		var move_dir := Vector3.ZERO

		if input_vec.length_squared() > 0.01:
			cancel_click_navigation()
			var cam_basis := Basis(Vector3.UP, cam_yaw)
			move_dir = (cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
		elif has_click_destination:
			if is_instance_valid(pending_interact_target):
				click_destination = pending_interact_target.global_position

			var to_dest := click_destination - global_position
			to_dest.y = 0.0
			var stop_dist := 2.65 if is_instance_valid(pending_interact_target) else 0.45

			# Önünü biri kestiyse ve hedef zaten konuşma mesafesindeyse yerinden etkileş
			if stuck_timer > 0.4 and is_instance_valid(pending_interact_target):
				stop_dist = 3.6

			if to_dest.length() <= stop_dist:
				var arrived_target := pending_interact_target
				cancel_click_navigation()
				if is_instance_valid(arrived_target):
					if rig:
						var face_d := arrived_target.global_position - global_position
						if face_d.length_squared() > 0.01:
							rig.rotation.y = atan2(face_d.x, face_d.z)
					interaction_requested.emit(arrived_target)
			else:
				move_dir = _steer_around_obstacles(_next_route_dir(to_dest), delta)
				# Engel takılma koruması
				if global_position.distance_to(last_pos_check) < 0.03:
					stuck_timer += delta
					if stuck_timer > 0.8 and stuck_timer - delta <= 0.8:
						detour_side = -detour_side if detour_side != 0.0 else 1.0
						detour_dir = to_dest.normalized().rotated(Vector3.UP, detour_side * 1.9)
						detour_timer = 0.7
						route_goal = Vector3.INF
					if stuck_timer > 3.0:
						cancel_click_navigation()
						stuck_timer = 0.0
				else:
					stuck_timer = maxf(stuck_timer - delta * 0.5, 0.0)
				last_pos_check = global_position

		if move_dir.length_squared() > 0.001:
			var accel := 32.0 if is_on_floor() else 14.0
			velocity.x = move_toward(velocity.x, move_dir.x * cur_speed, accel * delta)
			velocity.z = move_toward(velocity.z, move_dir.z * cur_speed, accel * delta)
			if rig:
				var target_angle := atan2(move_dir.x, move_dir.z)
				rig.rotation.y = lerp_angle(rig.rotation.y, target_angle, 13.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
	else:
		cancel_click_navigation()
		velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)

	# İpek gibi yumuşak kamera takibi (SpringArm3D + Lerp + Dinamik Sprint FOV)
	cam_yaw = lerp_angle(cam_yaw, target_cam_yaw, clampf(14.0 * delta, 0.0, 1.0))
	cam_pitch = lerpf(cam_pitch, target_cam_pitch, clampf(14.0 * delta, 0.0, 1.0))
	cam_distance = lerpf(cam_distance, target_cam_distance, clampf(10.0 * delta, 0.0, 1.0))
	_update_camera_transform()

	_try_step_up(delta)
	move_and_slide()

	global_position.x = clampf(global_position.x, -city_bounds_limit, city_bounds_limit)
	global_position.z = clampf(global_position.z, -city_bounds_limit, city_bounds_limit)

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if camera_3d:
		var want_fov := 62.5 if (horiz_speed > walk_speed * 1.15) else 56.0
		camera_3d.fov = lerpf(camera_3d.fov, want_fov, clampf(7.0 * delta, 0.0, 1.0))
	if foot_dust:
		foot_dust.emitting = is_on_floor() and horiz_speed > 2.2

	CharacterMeshBuilder.animate_rig(rig, anim_time, horiz_speed / maxf(walk_speed, 1.0))

	_update_compass_and_proximity()


## Hesaplanan yolun sıradaki dönüş noktasına bakar; hedef yer değiştirdiyse yolu yeniler.
func _next_route_dir(to_dest: Vector3) -> Vector3:
	if paths == null:
		return to_dest.normalized()
	if route_goal.distance_to(click_destination) > 2.0:
		route_goal = click_destination
		route = paths.find(global_position, click_destination)
	while not route.is_empty():
		var gap := route[0] - global_position
		gap.y = 0.0
		if gap.length() > 0.45:
			return gap.normalized()
		route.remove_at(0)
	return to_dest.normalized()


## Tıklayarak yürürken önüne engel çıkarsa duvar boyunca kayarak çevresinden dolaşır.
func _steer_around_obstacles(want: Vector3, delta: float) -> Vector3:
	detour_timer -= delta
	if is_on_wall():
		var n := get_wall_normal()
		n.y = 0.0
		n = n.normalized()
		if n.length_squared() > 0.5 and want.dot(n) < -0.15:
			var tangent := Vector3(-n.z, 0.0, n.x)
			if detour_timer <= -0.6 or detour_side == 0.0:
				detour_side = 1.0 if tangent.dot(want) >= 0.0 else -1.0
			detour_dir = (tangent * detour_side - n * 0.08).normalized()
			detour_timer = 0.28
	return detour_dir if detour_timer > 0.0 else want


## Basamak, köprü ve iskele gibi yarım metreye kadar yükseltilere takılmadan çıkar.
func _try_step_up(delta: float) -> void:
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	if not is_on_floor() or motion.length_squared() < 0.0001 or not test_move(global_transform, motion):
		return
	var ahead := motion.normalized() * maxf(motion.length(), 0.22)
	for h in [0.25, 0.48]:
		var raised := global_transform.translated(Vector3.UP * h)
		if not test_move(global_transform, Vector3.UP * h) and not test_move(raised, ahead):
			global_position.y += h
			return


func _update_compass_and_proximity() -> void:
	if has_quest_target and compass_pivot:
		var to_quest := active_quest_target_pos - global_position
		to_quest.y = 0.0
		if to_quest.length_squared() > 0.25:
			compass_pivot.rotation.y = atan2(to_quest.x, to_quest.z)

	var best_node: Node3D = null
	var best_dist: float = 3.65

	for cand in interact_candidates:
		if not is_instance_valid(cand) or not cand.visible:
			continue
		if cand is NPC3D:
			var d_npc := global_position.distance_to(cand.global_position)
			if d_npc < 5.5:
				(cand as NPC3D).face_towards(global_position)
			if d_npc < best_dist:
				best_dist = d_npc
				best_node = cand
		elif cand is Interactable3D:
			var d_obj := global_position.distance_to(cand.global_position)
			var reach := best_dist + (0.1 if (cand as Interactable3D).structure_type == "home_chest" else 0.65)
			if d_obj < reach:
				best_dist = d_obj
				best_node = cand

	if best_node != current_nearest_target:
		current_nearest_target = best_node
		if current_nearest_target == null:
			nearby_target_changed.emit("", false)
		elif current_nearest_target is NPC3D:
			var n := current_nearest_target as NPC3D
			nearby_target_changed.emit("%s: %s  [Sol Tık / E]" % ["Sohbet / Alışveriş" if n.has_meta("satici") else "Konuş", n.npc_name], true)
		elif current_nearest_target is Interactable3D:
			var o := current_nearest_target as Interactable3D
			var verb := "Müdahale Et"
			if o.action_id == "home_chest":
				verb = "Ev Sandığı & Stoğu"
			elif o.action_id == "player_market_stall":
				verb = "Pazar Tezgâhı"
			elif o.action_id == "fishing_spot":
				verb = "Balık Tut (Olta At)"
			elif o.action_id == "farm_plot_station":
				verb = "Tarla İşle & Ürün Seç"
			elif o.action_id == "production_bench":
				verb = "Ürün Üret"
			elif o.has_meta("custom_id"):
				verb = "İncele"
			nearby_target_changed.emit("%s  [E]" % verb, true)
