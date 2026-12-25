extends RefCounted

## Tıklayarak yürüme için yol bulucu: şehrin engellerini 1 metrelik karelere işler,
## karakter binaların, tezgâhların ve ağaçların çevresinden dolaşır.

const HALF := 116
const BODY := 0.55 # karakterin yarıçapı + küçük pay

var grid := AStarGrid2D.new()


func build(stage: Node3D, theme_id: String) -> void:
	grid.region = Rect2i(-HALF, -HALF, HALF * 2, HALF * 2)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for cs in stage.find_children("*", "CollisionShape3D", true, false):
		var holder := (cs as Node).get_parent() as CollisionObject3D
		if holder == null or holder is CharacterBody3D or holder.collision_layer & 5 == 0:
			continue
		if holder is NPC3D and (holder as NPC3D).waypoints.size() > 1:
			continue
		var half := Vector3.ZERO
		var shape: Shape3D = cs.shape
		if shape is BoxShape3D:
			half = (shape as BoxShape3D).size * 0.5
		elif shape is CylinderShape3D or shape is CapsuleShape3D:
			half = Vector3(shape.radius, shape.height * 0.5, shape.radius)
		elif shape is SphereShape3D:
			half = Vector3.ONE * shape.radius
		else:
			continue
		var xf: Transform3D = cs.global_transform
		var box := xf * AABB(-half, half * 2.0)
		var ground := WorldBuilder3D.sample_height(xf.origin.x, xf.origin.z, theme_id)
		if box.end.y - ground < 0.5 or box.position.y - ground > 1.8:
			continue
		var inv := xf.affine_inverse()
		for x in range(floori(box.position.x - BODY), ceili(box.end.x + BODY) + 1):
			for z in range(floori(box.position.z - BODY), ceili(box.end.z + BODY) + 1):
				var c := Vector2i(x, z)
				if not grid.is_in_boundsv(c):
					continue
				var p := inv * Vector3(x, xf.origin.y, z)
				if absf(p.x) < half.x + BODY and absf(p.z) < half.z + BODY:
					grid.set_point_solid(c)


func _free_cell(p: Vector3) -> Vector2i:
	var c := Vector2i(clampi(roundi(p.x), -HALF, HALF - 1), clampi(roundi(p.z), -HALF, HALF - 1))
	for r in range(0, 9):
		var best := Vector2i.MAX
		var gap := INF
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var n := c + Vector2i(x, z)
				if maxi(absi(x), absi(z)) == r and grid.is_in_boundsv(n) and not grid.is_point_solid(n):
					var d := Vector2(n).distance_to(Vector2(p.x, p.z))
					if d < gap:
						gap = d
						best = n
		if best != Vector2i.MAX:
			return best
	return c


## Yolun dönüş noktaları (y = 0). Düz gidilebiliyorsa boş döner.
func find(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ids := grid.get_id_path(_free_cell(from), _free_cell(to), true)
	var i := 0
	while i < ids.size() - 1:
		var j := ids.size() - 1
		while j > i + 1 and not _clear_line(ids[i], ids[j]):
			j -= 1
		out.append(Vector3(ids[j].x, 0.0, ids[j].y))
		i = j
	return out


func _clear_line(a: Vector2i, b: Vector2i) -> bool:
	var steps := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	for s in range(1, steps):
		var p := Vector2(a).lerp(Vector2(b), float(s) / float(steps))
		if grid.is_point_solid(Vector2i(p.round())):
			return false
	return true
