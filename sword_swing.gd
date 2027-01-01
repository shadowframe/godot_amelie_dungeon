extends RefCounted

# Geometry in character space. Angles run from the wielder's right to left,
# reversed for the backhand. The third cut stays level and sweeps wider.
const COLORS = [Color("fff2ae"), Color("ffd28c"), Color("ff9962")]
const SHOULDER = Vector3(-0.09989677, 0.1115, 0.0115)
var torso_origin: Vector3
var enemy := false
const ARM_LENGTH = 0.2 * 2.25
const BLADE_LENGTH = 0.35 * 1.45 * 2.25
var index: int
var start: float
var finish: float
var yaw: float
var arm_dir: Vector3
var grip: Vector3
var tip: Vector3
var weight: float
var mesh := ImmediateMesh.new()
var ribbon := MeshInstance3D.new()

func setup(parent, hostile := false):
	enemy = hostile
	var rig: Skeleton3D = parent.find_children("*","Skeleton3D",true,false)[0]
	torso_origin = rig.get_bone_global_rest(rig.find_bone("torso")).origin
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ribbon.material_override = mat
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ribbon.mesh = mesh
	parent.add_child(ribbon)

func begin(step: int):
	index = step - 1
	start = 0.18 if index == 2 else 0.10
	finish = 0.39 if index == 2 else 0.245
	if enemy:
		start = 0.70
		finish = 0.92
	weight = 0.0

func angle_at(t: float) -> float:
	var limit := deg_to_rad(80.0 if index == 2 else 55.0)
	var phase := clampf((t-start)/(finish-start), -0.15, 1.15)
	return lerpf(-limit, limit, phase) * (-1.0 if index == 1 else 1.0)

func direction(angle: float) -> Vector3:
	var slope := -0.05 if index == 2 else -0.30 * angle
	return Vector3(sin(angle), slope, cos(angle)).normalized()

func shoulder(angle: float) -> Vector3:
	return (torso_origin + SHOULDER.rotated(Vector3.UP, 0.68*angle + 0.26)) * 2.25

func update(t: float, duration: float):
	var angle := angle_at(t)
	yaw = 0.68*angle + 0.26
	arm_dir = direction(angle)
	grip = shoulder(angle) + arm_dir * ARM_LENGTH
	tip = grip + arm_dir * BLADE_LENGTH
	weight = smoothstep(0.0, start, t) * (1.0 - smoothstep(finish, duration, t))
	draw_ribbon(t)

func connects(local: Vector3, t: float, dt: float) -> bool:
	# Subdivide the swept edge so even fast cuts cannot skip a target.
	if t < start or t-dt > finish: return false
	var point := Vector2(local.x, local.z)
	for i in 5:
		var angle := angle_at(lerpf(maxf(start,t-dt), minf(t,finish), i/4.0))
		var hand := shoulder(angle) + direction(angle)*ARM_LENGTH
		var end := hand + direction(angle)*BLADE_LENGTH
		var nearest := Geometry2D.get_closest_point_to_segment(point, Vector2(hand.x,hand.z), Vector2(end.x,end.z))
		if nearest.distance_squared_to(point) <= 0.27*0.27: return true
	return false

func draw_ribbon(t: float):
	mesh.clear_surfaces()
	var first := maxf(start, t-0.11)
	var last := minf(t, finish)
	if first >= last: return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 13:
		var f := i/12.0
		var angle := angle_at(lerpf(first,last,f))
		var color: Color = Color("ff6745") if enemy else COLORS[index]
		color.a = 0.94 * sqrt(f) * (1.0-smoothstep(finish,finish+0.11,t))
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(shoulder(angle)+direction(angle)*(ARM_LENGTH+BLADE_LENGTH))
		color.a *= 0.28
		mesh.surface_set_color(color)
		mesh.surface_add_vertex(shoulder(angle)+direction(angle)*(ARM_LENGTH+BLADE_LENGTH*(1.0-0.65*f)))
	mesh.surface_end()
