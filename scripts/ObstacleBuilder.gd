extends RefCounted

## Şehir kurulduktan sonra çarpışması olmayan duvar, ağaç, sütun, tezgâh vb. nesnelere otomatik çarpışma ekler.
## Yeni eklenen modellerin de içinden geçilmemesi için şekiller elle değil, modelin kendisinden üretilir.

## Küçük engeller ayrı katmanda: oyuncuyu durdurur ama kamerayı sıkıştırmaz ve fare tıklamasını kesmez.
const LAYER_WORLD := 1
const LAYER_SMALL := 4

const MIN_TOP := 0.42 # Bundan alçaklar (yol, kaldırım, su) üzerinden yürünür
const MAX_BOTTOM := 1.7 # Bundan yüksekte başlayanların (tente, taç yaprak, kemer) altından geçilir


static func build(stage: Node3D, theme_id: String) -> void:
	var small := _make_body(stage, "KucukEngeller", LAYER_SMALL)
	var large := _make_body(stage, "BuyukEngeller", LAYER_WORLD)
	_scan(stage, stage.global_transform.affine_inverse(), theme_id, small, large)


static func _make_body(stage: Node3D, body_name: String, layer: int) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = body_name
	b.collision_layer = layer
	b.collision_mask = 0
	stage.add_child(b)
	return b


static func _scan(node: Node, to_stage: Transform3D, theme_id: String, small: StaticBody3D, large: StaticBody3D) -> void:
	for c in node.get_children():
		# Kendi çarpışması olanlar (evler, zemin, etkileşim yapıları, NPC'ler) atlanır.
		if c is CollisionObject3D:
			continue
		if c is MeshInstance3D and c.visible:
			_add_shape(c.mesh, to_stage * c.global_transform, theme_id, small, large)
		elif c is MultiMeshInstance3D and not c.name.begins_with("CityDistrict"):
			for i in range(c.multimesh.instance_count):
				_add_shape(c.multimesh.mesh, to_stage * c.global_transform * c.multimesh.get_instance_transform(i), theme_id, small, large)
		_scan(c, to_stage, theme_id, small, large)


static func _add_shape(mesh: Mesh, xf: Transform3D, theme_id: String, small: StaticBody3D, large: StaticBody3D) -> void:
	if mesh == null or mesh is ArrayMesh: # Arazi ve yol şeritleri
		return
	var box := xf * mesh.get_aabb()
	var center := box.get_center()
	var ground := WorldBuilder3D.sample_height(center.x, center.z, theme_id)
	if box.end.y - ground < MIN_TOP or box.position.y - ground > MAX_BOTTOM:
		return
	var width := maxf(box.size.x, box.size.z)
	if width < 0.45 and box.size.y < 0.8: # Ekin sapı, küçük kap kacak
		return

	var scl := xf.basis.get_scale()
	var size := mesh.get_aabb().size * scl
	var col := CollisionShape3D.new()
	if mesh is CylinderMesh or mesh is SphereMesh or mesh is TorusMesh:
		var cyl := CylinderShape3D.new()
		var tight := 0.88 if mesh is SphereMesh else 1.0
		cyl.radius = minf(size.x, size.z) * 0.5 * tight
		cyl.height = size.y
		if mesh is SphereMesh and absf(size.x - size.z) > 0.6: # Tekne gövdesi gibi uzun küreler
			var b := BoxShape3D.new()
			b.size = size * Vector3(0.88, 1.0, 0.8)
			col.shape = b
		else:
			col.shape = cyl
	else:
		var bs := BoxShape3D.new()
		bs.size = size
		col.shape = bs
	col.transform = Transform3D(xf.basis.orthonormalized(), xf * mesh.get_aabb().get_center())
	(large if width > 2.0 and box.size.y > 2.2 else small).add_child(col)
