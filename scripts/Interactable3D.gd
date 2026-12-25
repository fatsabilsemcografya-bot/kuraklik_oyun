class_name Interactable3D
extends StaticBody3D

const RealisticShaders = preload("res://scripts/RealisticShaders.gd")

## 12 Karaktere Özel Fotogerçekçi Dokulu 3D İş Yapıları, Merkez Su Sarnıçları ve Açılır Kapaklı 3D Ev Sandığı
## Kalıcı 3D yazı kalabalığı kaldırıldı; fare hover halkası, sağ tık menüsü ve yumuşak işaretçilerle çalışır.

var object_id: String = ""
var action_id: String = "" # Etkileşimde açılacak pencere; varsayılan object_id, Test Ekranı eklemelerinde yapı türüne göre
var display_label: String = ""
var inspect_desc: String = ""
var structure_type: String = "urartu_quarry_canal"
var is_quest_target: bool = false
var is_completed: bool = false
var is_chest_open: bool = false

var quest_marker: MeshInstance3D
var quest_ring: MeshInstance3D
var hover_ring: MeshInstance3D
var chest_lid_pivot: Node3D
var stall_item_meshes: Array[Node3D] = []
var water_visuals: Array[Node3D] = []
var rotating_parts: Array[Node3D] = []
var anim_time: float = 0.0


func setup(id_str: String, data: Dictionary, mat_stone: Material, mat_water: Material, theme_id: String = "hittite_palace") -> void:
	object_id = id_str
	action_id = id_str
	display_label = data.get("label", "Su Yapısı")
	inspect_desc = data.get("desc", "Kuraklıkla mücadele kapsamında inşa edilmiş tarihsel dönem yapısı.")
	structure_type = data.get("type", "urartu_quarry_canal")
	position = data.get("pos", Vector3.ZERO)
	position.y = WorldBuilder3D.sample_height(position.x, position.z, theme_id)

	input_ray_pickable = true
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	if structure_type == "home_chest":
		box.size = Vector3(1.55, 1.25, 1.15)
		col.position = Vector3(0.0, 0.62, 0.0)
	elif structure_type == "market_stall" or structure_type == "production_bench" or structure_type == "fishing_spot" or structure_type == "farm_plot_station":
		box.size = Vector3(3.4, 2.5, 2.6)
		col.position = Vector3(0.0, 1.25, 0.0)
	else:
		box.size = Vector3(3.6, 2.8, 3.6)
		col.position = Vector3(0.0, 1.4, 0.0)
	col.shape = box
	add_child(col)

	_build_structure_geometry(mat_stone, mat_water)

	var ring_r := 0.92 if structure_type == "home_chest" else 2.05
	hover_ring = MeshInstance3D.new()
	var h_torus := TorusMesh.new()
	h_torus.inner_radius = ring_r
	h_torus.outer_radius = ring_r + 0.10
	hover_ring.mesh = h_torus
	hover_ring.material_override = CharacterMeshBuilder.make_mat(Color(0.88, 0.74, 0.38), 0.35, 0.3, 0.45)
	hover_ring.position = Vector3(0.0, 0.05, 0.0)
	hover_ring.visible = false
	add_child(hover_ring)

	quest_marker = MeshInstance3D.new()
	var drop := PrismMesh.new()
	drop.size = Vector3(0.34, 0.42, 0.34)
	quest_marker.mesh = drop
	quest_marker.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	quest_marker.material_override = CharacterMeshBuilder.make_mat(Color(0.92, 0.74, 0.28), 0.28, 0.45, 0.85)
	quest_marker.position = Vector3(0.0, 3.25, 0.0)
	quest_marker.visible = false
	add_child(quest_marker)

	quest_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = ring_r
	torus.outer_radius = ring_r + 0.14
	quest_ring.mesh = torus
	quest_ring.material_override = CharacterMeshBuilder.make_mat(Color(0.92, 0.74, 0.28), 0.32, 0.35, 0.65)
	quest_ring.position = Vector3(0.0, 0.05, 0.0)
	quest_ring.visible = false
	add_child(quest_ring)


func get_popup_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.45 if structure_type == "home_chest" else 2.85, 0.0)


func set_hovered(hov: bool) -> void:
	if hover_ring:
		hover_ring.visible = hov and not is_quest_target


func set_chest_open(open_flag: bool) -> void:
	is_chest_open = open_flag


func _build_structure_geometry(mat_stone: Material, mat_water: Material) -> void:
	var mat_wood := RealisticShaders.get_wood_mat(Color(0.90, 0.84, 0.76), 0.60)
	var mat_bronze := RealisticShaders.get_metal_mat(Color(0.74, 0.56, 0.28), 0.36, 0.82)
	var mat_steel := RealisticShaders.get_metal_mat(Color(0.36, 0.40, 0.45), 0.38, 0.84)
	var mat_clay := RealisticShaders.get_roof_mat(Color(0.92, 0.78, 0.68), 0.90)
	var mat_awning := RealisticShaders.get_awning_mat(Color(0.98, 0.95, 0.90), 0.65)
	var mat_burlap := RealisticShaders.get_cloth_mat(Color(0.78, 0.68, 0.50), 1.40)
	var mat_solar := RealisticShaders.get_metal_mat(Color(0.09, 0.20, 0.38), 0.24, 0.70)
	var mat_white := RealisticShaders.get_plaster_mat(Color(0.95, 0.93, 0.89), 0.45)

	match structure_type:
		"fishing_spot":
			# Gerçekçi Ahşap Balıkçı İskelesi, Taş Rıhtım Çevresi ve Bağlı Sandal
			var rim_pond := TorusMesh.new()
			rim_pond.inner_radius = 2.55
			rim_pond.outer_radius = 2.95
			CharacterMeshBuilder._add_mesh(self, rim_pond, mat_stone, Vector3(-0.8, 0.08, 0.0))
			var pond := CylinderMesh.new()
			pond.top_radius = 2.68
			pond.bottom_radius = 2.75
			pond.height = 0.16
			CharacterMeshBuilder._add_mesh(self, pond, mat_water, Vector3(-0.8, 0.06, 0.0))
			var jetty := BoxMesh.new()
			jetty.size = Vector3(3.1, 0.18, 1.75)
			CharacterMeshBuilder._add_mesh(self, jetty, mat_wood, Vector3(0.85, 0.42, 0.0))
			for jx in [-0.45, 0.85, 2.15]:
				for jz in [-0.72, 0.72]:
					var pile := CylinderMesh.new()
					pile.top_radius = 0.10
					pile.bottom_radius = 0.11
					pile.height = 0.95
					CharacterMeshBuilder._add_mesh(self, pile, mat_wood, Vector3(jx, 0.34, jz))
			# Halat babası ve hasır balık sepetleri
			for bz_p in [-0.55, 0.55]:
				var basket_f := CylinderMesh.new()
				basket_f.top_radius = 0.24
				basket_f.bottom_radius = 0.18
				basket_f.height = 0.34
				CharacterMeshBuilder._add_mesh(self, basket_f, mat_burlap, Vector3(1.55, 0.66, bz_p))

		"farm_plot_station":
			# Gerçekçi Ahşap Çiftlik Tezgâhı, Su Fıçısı, Çuvallar ve Terrakota Küpler
			var table_f := BoxMesh.new()
			table_f.size = Vector3(2.35, 0.12, 1.15)
			CharacterMeshBuilder._add_mesh(self, table_f, mat_wood, Vector3(0.0, 0.78, 0.0))
			for lx in [-1.0, 1.0]:
				for lz in [-0.45, 0.45]:
					var leg := BoxMesh.new()
					leg.size = Vector3(0.12, 0.76, 0.12)
					CharacterMeshBuilder._add_mesh(self, leg, mat_wood, Vector3(lx, 0.38, lz))
			var w_barrel := CylinderMesh.new()
			w_barrel.top_radius = 0.36
			w_barrel.bottom_radius = 0.33
			w_barrel.height = 0.88
			CharacterMeshBuilder._add_mesh(self, w_barrel, mat_wood, Vector3(1.52, 0.44, 0.1))
			for h_y in [0.22, 0.66]:
				var hoop := TorusMesh.new()
				hoop.inner_radius = 0.33
				hoop.outer_radius = 0.37
				CharacterMeshBuilder._add_mesh(self, hoop, mat_steel, Vector3(1.52, h_y, 0.1))
			var w_top := CylinderMesh.new()
			w_top.top_radius = 0.31
			w_top.bottom_radius = 0.31
			w_top.height = 0.06
			CharacterMeshBuilder._add_mesh(self, w_top, mat_water, Vector3(1.52, 0.86, 0.1))
			for sx_f in [-0.55, 0.15]:
				var sack := SphereMesh.new()
				sack.radius = 0.27
				sack.height = 0.46
				CharacterMeshBuilder._add_mesh(self, sack, mat_burlap, Vector3(sx_f, 1.02, 0.0), Vector3.ZERO, Vector3(1.1, 0.88, 0.95))
			var jar_f := SphereMesh.new()
			jar_f.radius = 0.22
			jar_f.height = 0.56
			CharacterMeshBuilder._add_mesh(self, jar_f, mat_clay, Vector3(0.75, 1.08, -0.15))

		"market_stall":
			# Fotogerçekçi Dokuma Tenteli Ahşap Pazar Tezgâhı + Bronz Terazi + 3 Sergi Bölmesi
			var counter_top := BoxMesh.new()
			counter_top.size = Vector3(3.0, 0.12, 1.42)
			CharacterMeshBuilder._add_mesh(self, counter_top, mat_wood, Vector3(0.0, 0.88, 0.0))
			var counter_body := BoxMesh.new()
			counter_body.size = Vector3(2.84, 0.82, 1.28)
			CharacterMeshBuilder._add_mesh(self, counter_body, mat_wood, Vector3(0.0, 0.41, 0.0))
			var cloth_front := BoxMesh.new()
			cloth_front.size = Vector3(2.88, 0.44, 1.33)
			CharacterMeshBuilder._add_mesh(self, cloth_front, mat_burlap, Vector3(0.0, 0.60, 0.0))
			for px in [-1.36, 1.36]:
				for pz in [-0.58, 0.58]:
					var pole := CylinderMesh.new()
					pole.top_radius = 0.06
					pole.bottom_radius = 0.07
					pole.height = 2.42
					CharacterMeshBuilder._add_mesh(self, pole, mat_wood, Vector3(px, 1.21, pz))
			var awning := BoxMesh.new()
			awning.size = Vector3(3.32, 0.07, 2.02)
			CharacterMeshBuilder._add_mesh(self, awning, mat_awning, Vector3(0.0, 2.44, 0.06), Vector3(8.0, 0.0, 0.0))
			var valance := BoxMesh.new()
			valance.size = Vector3(3.30, 0.18, 0.05)
			CharacterMeshBuilder._add_mesh(self, valance, mat_awning, Vector3(0.0, 2.24, 1.02))
			# Tezgâh üstü bronz terazi
			var sc_post := CylinderMesh.new()
			sc_post.top_radius = 0.03
			sc_post.bottom_radius = 0.05
			sc_post.height = 0.48
			CharacterMeshBuilder._add_mesh(self, sc_post, mat_bronze, Vector3(1.14, 1.16, -0.25))
			var sc_beam := CylinderMesh.new()
			sc_beam.top_radius = 0.02
			sc_beam.bottom_radius = 0.02
			sc_beam.height = 0.46
			CharacterMeshBuilder._add_mesh(self, sc_beam, mat_bronze, Vector3(1.14, 1.38, -0.25), Vector3(0.0, 0.0, 90.0))
			stall_item_meshes.clear()
			for sx in [-0.85, -0.15, 0.55]:
				var good_holder := Node3D.new()
				good_holder.position = Vector3(sx, 1.04, 0.10)
				good_holder.visible = false
				add_child(good_holder)
				var basket := CylinderMesh.new()
				basket.top_radius = 0.24
				basket.bottom_radius = 0.19
				basket.height = 0.20
				CharacterMeshBuilder._add_mesh(good_holder, basket, mat_burlap, Vector3.ZERO)
				var good_orb := SphereMesh.new()
				good_orb.radius = 0.17
				good_orb.height = 0.28
				CharacterMeshBuilder._add_mesh(good_holder, good_orb, mat_clay, Vector3(0.0, 0.14, 0.0))
				stall_item_meshes.append(good_holder)

		"production_bench":
			# Çalışma Alanı Mesleki Üretim Tezgâhı (Pazarda satmak için ürün üretir)
			var bench_b := BoxMesh.new()
			bench_b.size = Vector3(2.4, 0.86, 1.2)
			CharacterMeshBuilder._add_mesh(self, bench_b, mat_wood, Vector3(0.0, 0.43, 0.0))
			var barrel := CylinderMesh.new()
			barrel.top_radius = 0.34
			barrel.bottom_radius = 0.32
			barrel.height = 0.82
			CharacterMeshBuilder._add_mesh(self, barrel, mat_wood, Vector3(-1.45, 0.41, 0.15))
			var anvil_jar := SphereMesh.new()
			anvil_jar.radius = 0.24
			anvil_jar.height = 0.48
			CharacterMeshBuilder._add_mesh(self, anvil_jar, mat_bronze, Vector3(0.35, 1.05, 0.0))

		"home_chest":
			# Evde Dönem Kuşaklı Ahşap & Bronz İşlemeli Açılır Kapaklı Sandık
			var chest_base := BoxMesh.new()
			chest_base.size = Vector3(1.18, 0.56, 0.74)
			CharacterMeshBuilder._add_mesh(self, chest_base, mat_wood, Vector3(0.0, 0.30, 0.0))
			for bx in [-0.46, 0.0, 0.46]:
				var strap := BoxMesh.new()
				strap.size = Vector3(0.08, 0.58, 0.78)
				CharacterMeshBuilder._add_mesh(self, strap, mat_bronze, Vector3(bx, 0.30, 0.0))
			var lock_plate := BoxMesh.new()
			lock_plate.size = Vector3(0.18, 0.20, 0.06)
			CharacterMeshBuilder._add_mesh(self, lock_plate, mat_bronze, Vector3(0.0, 0.48, 0.38))

			# Menteşeli yuvarlak sandık kapağı
			chest_lid_pivot = Node3D.new()
			chest_lid_pivot.position = Vector3(0.0, 0.58, -0.36)
			add_child(chest_lid_pivot)

			var lid_box := BoxMesh.new()
			lid_box.size = Vector3(1.20, 0.14, 0.76)
			CharacterMeshBuilder._add_mesh(chest_lid_pivot, lid_box, mat_wood, Vector3(0.0, 0.07, 0.36))
			var lid_arch := CylinderMesh.new()
			lid_arch.top_radius = 0.36
			lid_arch.bottom_radius = 0.36
			lid_arch.height = 1.18
			CharacterMeshBuilder._add_mesh(chest_lid_pivot, lid_arch, mat_wood, Vector3(0.0, 0.14, 0.36), Vector3(0.0, 0.0, 90.0), Vector3(0.62, 1.0, 1.0))
			for lbx in [-0.46, 0.46]:
				var l_strap := TorusMesh.new()
				l_strap.inner_radius = 0.33
				l_strap.outer_radius = 0.39
				CharacterMeshBuilder._add_mesh(chest_lid_pivot, l_strap, mat_bronze, Vector3(lbx, 0.14, 0.36), Vector3(0.0, 0.0, 90.0), Vector3(0.64, 1.0, 1.0))

		"central_sluice":
			var base := CylinderMesh.new()
			base.top_radius = 2.15
			base.bottom_radius = 2.38
			base.height = 1.15
			CharacterMeshBuilder._add_mesh(self, base, mat_stone, Vector3(0.0, 0.57, 0.0))
			var rim_t := TorusMesh.new()
			rim_t.inner_radius = 1.85
			rim_t.outer_radius = 2.22
			CharacterMeshBuilder._add_mesh(self, rim_t, mat_stone, Vector3(0.0, 1.14, 0.0))
			var inner_pit := CylinderMesh.new()
			inner_pit.top_radius = 1.68
			inner_pit.bottom_radius = 1.68
			inner_pit.height = 0.25
			CharacterMeshBuilder._add_mesh(self, inner_pit, CharacterMeshBuilder.make_mat(Color(0.14, 0.12, 0.10), 0.9), Vector3(0.0, 0.98, 0.0))
			var w_cyl := CylinderMesh.new()
			w_cyl.top_radius = 1.72
			w_cyl.bottom_radius = 1.72
			w_cyl.height = 0.32
			var w_node := CharacterMeshBuilder._add_mesh(self, w_cyl, mat_water, Vector3(0.0, 1.05, 0.0))
			w_node.visible = false
			water_visuals.append(w_node)
			var pillar := CylinderMesh.new()
			pillar.top_radius = 0.22
			pillar.bottom_radius = 0.26
			pillar.height = 2.45
			CharacterMeshBuilder._add_mesh(self, pillar, mat_stone, Vector3(-1.35, 1.22, 0.0))
			CharacterMeshBuilder._add_mesh(self, pillar, mat_stone, Vector3(1.35, 1.22, 0.0))
			var lintel := CapsuleMesh.new()
			lintel.radius = 0.26
			lintel.height = 3.4
			CharacterMeshBuilder._add_mesh(self, lintel, mat_stone, Vector3(0.0, 2.52, 0.0), Vector3(0.0, 0.0, 90.0))
			var wheel := TorusMesh.new()
			wheel.inner_radius = 0.30
			wheel.outer_radius = 0.40
			var wheel_node := CharacterMeshBuilder._add_mesh(self, wheel, mat_bronze, Vector3(0.0, 1.85, 0.35), Vector3(90.0, 0.0, 0.0))
			rotating_parts.append(wheel_node)

		"ionian_harbor_work":
			var deck := BoxMesh.new()
			deck.size = Vector3(3.6, 0.22, 3.0)
			CharacterMeshBuilder._add_mesh(self, deck, mat_wood, Vector3(0.0, 0.55, 0.0))
			for lx in [-1.5, 1.5]:
				for lz in [-1.2, 1.2]:
					var post := CylinderMesh.new()
					post.top_radius = 0.11
					post.bottom_radius = 0.13
					post.height = 2.4
					CharacterMeshBuilder._add_mesh(self, post, mat_wood, Vector3(lx, 1.2, lz))
			var net_frame := BoxMesh.new()
			net_frame.size = Vector3(3.3, 0.08, 2.5)
			CharacterMeshBuilder._add_mesh(self, net_frame, CharacterMeshBuilder.make_mat(Color(0.16, 0.48, 0.68), 0.75), Vector3(0.0, 2.38, 0.0), Vector3(4.0, 0.0, 0.0))
			for ax in [-0.9, -0.3, 0.3, 0.9]:
				var amp := SphereMesh.new()
				amp.radius = 0.20
				amp.height = 0.68
				CharacterMeshBuilder._add_mesh(self, amp, mat_clay, Vector3(ax, 1.0, 0.65))
			var w_trough := BoxMesh.new()
			w_trough.size = Vector3(2.4, 0.26, 0.75)
			var wn := CharacterMeshBuilder._add_mesh(self, w_trough, mat_water, Vector3(0.0, 0.82, -0.65))
			wn.visible = false
			water_visuals.append(wn)

		"urartu_quarry_canal":
			var arch_wall := BoxMesh.new()
			arch_wall.size = Vector3(3.6, 1.9, 1.2)
			CharacterMeshBuilder._add_mesh(self, arch_wall, mat_stone, Vector3(0.0, 0.95, -0.55))
			var trough := BoxMesh.new()
			trough.size = Vector3(3.7, 0.26, 0.68)
			var w_tr := CharacterMeshBuilder._add_mesh(self, trough, mat_water, Vector3(0.0, 1.92, -0.55))
			w_tr.visible = false
			water_visuals.append(w_tr)
			var mast := CylinderMesh.new()
			mast.top_radius = 0.11
			mast.bottom_radius = 0.14
			mast.height = 2.9
			CharacterMeshBuilder._add_mesh(self, mast, mat_wood, Vector3(1.1, 1.45, 0.85))
			var boom := CapsuleMesh.new()
			boom.radius = 0.08
			boom.height = 2.3
			CharacterMeshBuilder._add_mesh(self, boom, mat_wood, Vector3(0.3, 2.65, 0.85), Vector3(0.0, 0.0, 72.0))
			var cut_block := BoxMesh.new()
			cut_block.size = Vector3(0.85, 0.65, 0.65)
			CharacterMeshBuilder._add_mesh(self, cut_block, mat_stone, Vector3(-0.85, 0.35, 0.95))

		"hittite_palace_silo":
			for sx in [-0.95, 0.95]:
				var silo := CylinderMesh.new()
				silo.top_radius = 0.82
				silo.bottom_radius = 1.06
				silo.height = 1.65
				CharacterMeshBuilder._add_mesh(self, silo, mat_stone, Vector3(sx, 0.82, 0.25))
				var lid := SphereMesh.new()
				lid.radius = 0.85
				lid.height = 0.60
				CharacterMeshBuilder._add_mesh(self, lid, mat_clay, Vector3(sx, 1.68, 0.25))
			var banner_pole := CylinderMesh.new()
			banner_pole.top_radius = 0.07
			banner_pole.bottom_radius = 0.09
			banner_pole.height = 3.1
			CharacterMeshBuilder._add_mesh(self, banner_pole, mat_bronze, Vector3(0.0, 1.55, -1.1))
			var royal_flag := BoxMesh.new()
			royal_flag.size = Vector3(1.1, 1.35, 0.06)
			CharacterMeshBuilder._add_mesh(self, royal_flag, CharacterMeshBuilder.make_mat(Color(0.62, 0.12, 0.14), 0.7), Vector3(0.0, 2.25, -1.05))
			var pool := BoxMesh.new()
			pool.size = Vector3(2.8, 0.24, 0.72)
			var wp := CharacterMeshBuilder._add_mesh(self, pool, mat_water, Vector3(0.0, 0.28, 1.45))
			wp.visible = false
			water_visuals.append(wp)

		"seljuk_qanat_work":
			var well_ring := CylinderMesh.new()
			well_ring.top_radius = 1.25
			well_ring.bottom_radius = 1.45
			well_ring.height = 1.05
			CharacterMeshBuilder._add_mesh(self, well_ring, mat_stone, Vector3(0.0, 0.52, 0.0))
			var turq_dome := SphereMesh.new()
			turq_dome.radius = 1.2
			turq_dome.height = 0.9
			CharacterMeshBuilder._add_mesh(self, turq_dome, CharacterMeshBuilder.make_mat(Color(0.09, 0.54, 0.62), 0.35), Vector3(0.0, 2.45, 0.0))
			for px in [-1.05, 1.05]:
				var p_col := CylinderMesh.new()
				p_col.top_radius = 0.16
				p_col.bottom_radius = 0.18
				p_col.height = 1.5
				CharacterMeshBuilder._add_mesh(self, p_col, mat_stone, Vector3(px, 1.68, 0.0))
			var winch := CylinderMesh.new()
			winch.top_radius = 0.14
			winch.bottom_radius = 0.14
			winch.height = 1.9
			var w_rot := CharacterMeshBuilder._add_mesh(self, winch, mat_wood, Vector3(0.0, 1.82, 0.0), Vector3(0.0, 0.0, 90.0))
			rotating_parts.append(w_rot)
			var w_core := CylinderMesh.new()
			w_core.top_radius = 1.05
			w_core.bottom_radius = 1.05
			w_core.height = 0.25
			var wc := CharacterMeshBuilder._add_mesh(self, w_core, mat_water, Vector3(0.0, 0.96, 0.0))
			wc.visible = false
			water_visuals.append(wc)

		"maya_pyramid_chultun":
			for step_i in range(3):
				var w_sz := 3.4 - float(step_i) * 0.85
				var step_b := BoxMesh.new()
				step_b.size = Vector3(w_sz, 0.55, w_sz)
				CharacterMeshBuilder._add_mesh(self, step_b, mat_stone, Vector3(-0.3, 0.28 + float(step_i) * 0.55, -0.3))
			var jade_altar := SphereMesh.new()
			jade_altar.radius = 0.50
			jade_altar.height = 0.80
			CharacterMeshBuilder._add_mesh(self, jade_altar, CharacterMeshBuilder.make_mat(Color(0.10, 0.64, 0.46), 0.4), Vector3(-0.3, 1.95, -0.3))
			var chultun := CylinderMesh.new()
			chultun.top_radius = 0.95
			chultun.bottom_radius = 1.1
			chultun.height = 0.65
			CharacterMeshBuilder._add_mesh(self, chultun, mat_stone, Vector3(1.15, 0.32, 1.15))
			var cw := CylinderMesh.new()
			cw.top_radius = 0.82
			cw.bottom_radius = 0.82
			cw.height = 0.22
			var cwn := CharacterMeshBuilder._add_mesh(self, cw, mat_water, Vector3(1.15, 0.58, 1.15))
			cwn.visible = false
			water_visuals.append(cwn)

		"qanat_noria":
			var base_pier := BoxMesh.new()
			base_pier.size = Vector3(2.8, 1.1, 1.4)
			CharacterMeshBuilder._add_mesh(self, base_pier, mat_stone, Vector3(0.0, 0.55, 0.0))
			var noria_piv := Node3D.new()
			noria_piv.position = Vector3(0.0, 1.85, 0.0)
			add_child(noria_piv)
			var rim := TorusMesh.new()
			rim.inner_radius = 1.25
			rim.outer_radius = 1.42
			CharacterMeshBuilder._add_mesh(noria_piv, rim, mat_wood, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
			for i in range(4):
				var spoke := BoxMesh.new()
				spoke.size = Vector3(2.65, 0.11, 0.11)
				CharacterMeshBuilder._add_mesh(noria_piv, spoke, mat_wood, Vector3.ZERO, Vector3(0.0, 0.0, float(i) * 45.0))
			rotating_parts.append(noria_piv)
			var flume := BoxMesh.new()
			flume.size = Vector3(3.2, 0.24, 0.62)
			var w_flume := CharacterMeshBuilder._add_mesh(self, flume, mat_water, Vector3(0.0, 1.05, 0.85))
			w_flume.visible = false
			water_visuals.append(w_flume)

		"ottoman_granary_divan":
			var granary := BoxMesh.new()
			granary.size = Vector3(2.4, 1.85, 2.2)
			CharacterMeshBuilder._add_mesh(self, granary, mat_stone, Vector3(-0.4, 0.92, -0.2))
			var dome := SphereMesh.new()
			dome.radius = 1.18
			dome.height = 1.22
			CharacterMeshBuilder._add_mesh(self, dome, CharacterMeshBuilder.make_mat(Color(0.42, 0.46, 0.52), 0.5, 0.35), Vector3(-0.4, 2.05, -0.2))
			var well_f := CylinderMesh.new()
			well_f.top_radius = 0.72
			well_f.bottom_radius = 0.82
			well_f.height = 0.85
			CharacterMeshBuilder._add_mesh(self, well_f, mat_stone, Vector3(1.25, 0.42, 0.85))
			var wf_w := CylinderMesh.new()
			wf_w.top_radius = 0.60
			wf_w.bottom_radius = 0.60
			wf_w.height = 0.22
			var wfn := CharacterMeshBuilder._add_mesh(self, wf_w, mat_water, Vector3(1.25, 0.78, 0.85))
			wfn.visible = false
			water_visuals.append(wfn)

		"anatolian_seed_well":
			var straw_cone := SphereMesh.new()
			straw_cone.radius = 1.15
			straw_cone.height = 1.8
			var mat_straw := CharacterMeshBuilder.make_mat(Color(0.84, 0.68, 0.24), 0.88)
			CharacterMeshBuilder._add_mesh(self, straw_cone, mat_straw, Vector3(-0.85, 0.75, 0.0))
			var stone_well := CylinderMesh.new()
			stone_well.top_radius = 0.78
			stone_well.bottom_radius = 0.88
			stone_well.height = 0.95
			CharacterMeshBuilder._add_mesh(self, stone_well, mat_stone, Vector3(0.95, 0.47, 0.2))
			var sweep := CapsuleMesh.new()
			sweep.radius = 0.07
			sweep.height = 2.4
			CharacterMeshBuilder._add_mesh(self, sweep, mat_wood, Vector3(0.95, 2.05, 0.2), Vector3(0.0, 0.0, 68.0))
			var post_w := CylinderMesh.new()
			post_w.top_radius = 0.10
			post_w.bottom_radius = 0.12
			post_w.height = 2.0
			CharacterMeshBuilder._add_mesh(self, post_w, mat_wood, Vector3(0.95, 1.0, 0.2))
			var sw := CylinderMesh.new()
			sw.top_radius = 0.66
			sw.bottom_radius = 0.66
			sw.height = 0.22
			var swn := CharacterMeshBuilder._add_mesh(self, sw, mat_water, Vector3(0.95, 0.88, 0.2))
			swn.visible = false
			water_visuals.append(swn)

		"granary_pump":
			var boiler := CapsuleMesh.new()
			boiler.radius = 0.56
			boiler.height = 2.0
			CharacterMeshBuilder._add_mesh(self, boiler, mat_steel, Vector3(-0.55, 1.0, 0.0))
			var stack := CylinderMesh.new()
			stack.top_radius = 0.16
			stack.bottom_radius = 0.18
			stack.height = 1.45
			CharacterMeshBuilder._add_mesh(self, stack, mat_steel, Vector3(-0.55, 2.35, 0.0))
			var flywheel := TorusMesh.new()
			flywheel.inner_radius = 0.52
			flywheel.outer_radius = 0.66
			var fw_node := CharacterMeshBuilder._add_mesh(self, flywheel, mat_bronze, Vector3(0.65, 1.25, 0.45), Vector3(90.0, 0.0, 0.0))
			rotating_parts.append(fw_node)
			var basin_w := CylinderMesh.new()
			basin_w.top_radius = 0.78
			basin_w.bottom_radius = 0.78
			basin_w.height = 0.28
			var w_out := CharacterMeshBuilder._add_mesh(self, basin_w, mat_water, Vector3(0.85, 0.25, -0.95))
			w_out.visible = false
			water_visuals.append(w_out)

		"modern_dam_control":
			var cabin := BoxMesh.new()
			cabin.size = Vector3(2.2, 2.1, 1.8)
			CharacterMeshBuilder._add_mesh(self, cabin, mat_white, Vector3(-0.55, 1.05, 0.0))
			var glass := BoxMesh.new()
			glass.size = Vector3(1.8, 0.75, 1.88)
			CharacterMeshBuilder._add_mesh(self, glass, CharacterMeshBuilder.make_mat(Color(0.14, 0.68, 0.92), 0.15, 0.3, 0.4), Vector3(-0.55, 1.35, 0.0))
			var dish := SphereMesh.new()
			dish.radius = 0.45
			dish.height = 0.35
			var dish_n := CharacterMeshBuilder._add_mesh(self, dish, mat_steel, Vector3(-0.55, 2.35, 0.0), Vector3(35.0, 0.0, 0.0))
			rotating_parts.append(dish_n)
			var g_tank := CapsuleMesh.new()
			g_tank.radius = 0.66
			g_tank.height = 1.8
			CharacterMeshBuilder._add_mesh(self, g_tank, mat_solar, Vector3(1.15, 0.9, 0.2))
			var cp := BoxMesh.new()
			cp.size = Vector3(2.6, 0.24, 0.72)
			var cpn := CharacterMeshBuilder._add_mesh(self, cp, mat_water, Vector3(0.2, 0.25, 1.35))
			cpn.visible = false
			water_visuals.append(cpn)

		"biofarm_greenhouse":
			var dome_g := SphereMesh.new()
			dome_g.radius = 1.58
			dome_g.height = 1.72
			var mat_bio := StandardMaterial3D.new()
			mat_bio.albedo_color = Color(0.24, 0.82, 0.56, 0.58)
			mat_bio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_bio.roughness = 0.18
			CharacterMeshBuilder._add_mesh(self, dome_g, mat_bio, Vector3(-0.35, 0.82, 0.0))
			var ring_base := TorusMesh.new()
			ring_base.inner_radius = 1.42
			ring_base.outer_radius = 1.66
			CharacterMeshBuilder._add_mesh(self, ring_base, mat_white, Vector3(-0.35, 0.14, 0.0))
			var pv := BoxMesh.new()
			pv.size = Vector3(1.4, 0.08, 1.0)
			CharacterMeshBuilder._add_mesh(self, pv, mat_solar, Vector3(1.35, 1.25, 0.6), Vector3(26.0, 0.0, 0.0))
			var bio_w := CylinderMesh.new()
			bio_w.top_radius = 1.35
			bio_w.bottom_radius = 1.35
			bio_w.height = 0.22
			var bwn := CharacterMeshBuilder._add_mesh(self, bio_w, mat_water, Vector3(-0.35, 0.36, 0.0))
			bwn.visible = false
			water_visuals.append(bwn)

		"modern_desal_plant":
			for tx in [-0.95, 0.15]:
				var tank := CapsuleMesh.new()
				tank.radius = 0.56
				tank.height = 2.2
				CharacterMeshBuilder._add_mesh(self, tank, mat_white, Vector3(tx, 1.08, -0.35))
				var band := TorusMesh.new()
				band.inner_radius = 0.48
				band.outer_radius = 0.59
				CharacterMeshBuilder._add_mesh(self, band, CharacterMeshBuilder.make_mat(Color(0.08, 0.58, 0.86), 0.3), Vector3(tx, 1.35, -0.35))
			var panel := BoxMesh.new()
			panel.size = Vector3(2.6, 0.08, 1.4)
			CharacterMeshBuilder._add_mesh(self, panel, mat_solar, Vector3(0.2, 1.4, 1.05), Vector3(28.0, 0.0, 0.0))
			var clean_pool := BoxMesh.new()
			clean_pool.size = Vector3(2.8, 0.26, 0.72)
			var w_clean := CharacterMeshBuilder._add_mesh(self, clean_pool, mat_water, Vector3(-0.15, 0.32, -1.35))
			w_clean.visible = false
			water_visuals.append(w_clean)


func set_quest_highlight(active: bool) -> void:
	is_quest_target = active
	if quest_marker:
		quest_marker.visible = active
	if quest_ring:
		quest_ring.visible = active


func update_stall_visual_slots(stall_slots: Array) -> void:
	for i in range(stall_item_meshes.size()):
		if i < stall_slots.size() and stall_slots[i] != null:
			stall_item_meshes[i].visible = true
		else:
			stall_item_meshes[i].visible = false


func set_completed_state(done: bool) -> void:
	is_completed = done
	for w in water_visuals:
		w.visible = done


func _process(delta: float) -> void:
	anim_time += delta
	if is_quest_target and quest_marker and quest_ring:
		quest_marker.position.y = 3.35 + sin(anim_time * 4.0) * 0.15
		var pulse := 1.0 + sin(anim_time * 4.0) * 0.07
		quest_ring.scale = Vector3(pulse, 1.0, pulse)

	if chest_lid_pivot:
		var target_pitch := deg_to_rad(-72.0 if is_chest_open else 0.0)
		chest_lid_pivot.rotation.x = lerpf(chest_lid_pivot.rotation.x, target_pitch, 8.5 * delta)

	if is_completed:
		for rp in rotating_parts:
			rp.rotate_y(delta * 1.4)
