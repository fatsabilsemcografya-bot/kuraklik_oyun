class_name RemotePlayer3D
extends Node3D

## Online Çok Oyunculu Modda Diğer Gerçek Oyuncuların 3D Karakter Temsili ve Yumuşak Ağ Enterpolasyonu

var peer_id: int = 0
var player_name: String = "Oyuncu"
var char_title: String = "Gezgin"
var costume_style: String = "ionian_fisherman"

var rig: Node3D
var name_label_3d: Label3D
var net_target_pos: Vector3 = Vector3.ZERO
var net_target_yaw: float = 0.0
var net_speed_ratio: float = 0.0
var anim_time: float = 0.0


func setup_remote_player(p_id: int, info: Dictionary) -> void:
	peer_id = p_id
	apply_profile(info)
	net_target_pos = info.get("pos", Vector3(2.5, 0.2, 20.0))
	global_position = net_target_pos


func apply_profile(info: Dictionary) -> void:
	player_name = str(info.get("player_name", "Oyuncu #%d" % peer_id))
	char_title = str(info.get("char_name", "Müttefik"))
	var new_style: String = str(info.get("costume_style", "ionian_fisherman"))

	if rig == null or new_style != costume_style:
		costume_style = new_style
		if rig != null:
			rig.queue_free()
		rig = CharacterMeshBuilder.build_character(costume_style)
		add_child(rig)

	if get_node_or_null("AllyRing") == null:
		var ring_mi := MeshInstance3D.new()
		ring_mi.name = "AllyRing"
		var torus := TorusMesh.new()
		torus.inner_radius = 0.54
		torus.outer_radius = 0.64
		ring_mi.mesh = torus
		ring_mi.position = Vector3(0.0, 0.04, 0.0)
		ring_mi.material_override = CharacterMeshBuilder.make_mat(Color(0.26, 0.82, 0.62), 0.30, 0.30, 0.65)
		add_child(ring_mi)

	if name_label_3d == null:
		name_label_3d = Label3D.new()
		name_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_label_3d.no_depth_test = false
		name_label_3d.pixel_size = 0.0042
		name_label_3d.font_size = 42
		name_label_3d.outline_size = 10
		name_label_3d.modulate = Color(0.88, 0.98, 0.90)
		name_label_3d.outline_modulate = Color(0.06, 0.08, 0.07, 0.92)
		name_label_3d.position = Vector3(0.0, 2.42, 0.0)
		add_child(name_label_3d)

	name_label_3d.text = "🌐 %s\n(%s)" % [player_name, char_title]


func update_network_state(pos: Vector3, yaw: float, spd_ratio: float) -> void:
	net_target_pos = pos
	net_target_yaw = yaw
	net_speed_ratio = spd_ratio
	if global_position.distance_to(net_target_pos) > 35.0:
		global_position = net_target_pos


func get_head_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 2.55, 0.0)


func _process(delta: float) -> void:
	anim_time += delta
	global_position = global_position.lerp(net_target_pos, clampf(14.0 * delta, 0.0, 1.0))
	if rig:
		rig.rotation.y = lerp_angle(rig.rotation.y, net_target_yaw, clampf(14.0 * delta, 0.0, 1.0))
		CharacterMeshBuilder.animate_rig(rig, anim_time, net_speed_ratio)
