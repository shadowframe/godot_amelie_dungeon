extends SkeletonModifier3D

# Layer the weapon arm over the imported jump, fall and ready poses.
var swing
var resting_spear: Node3D
var weapon: Node3D
var thrust := false
var aerial := false
var windup := 0.0
var extension := 0.0
var weight := 0.0
var height := 0.0

func pose(item: Node3D, is_spear: bool, airborne: bool, t: float, impact: float, end: float, lift: float):
	weapon = item
	thrust = is_spear
	aerial = airborne
	height = lift
	windup = smoothstep(0.0, impact * 0.45, t)
	extension = smoothstep(maxf(impact * 0.45, impact - 0.14), impact, t)
	if thrust: extension *= 1.0 - smoothstep(end - 0.15, end - 0.035, t)
	weight = smoothstep(0.0, minf(impact * 0.45, 0.08), t) * (1.0 - smoothstep(end - 0.15, end, t))

func _process_modification():
	var rig := get_skeleton()
	var arm := rig.find_bone("arm-right")
	if swing != null:
		var torso_id := rig.find_bone("torso")
		var turn := Quaternion(Vector3.UP, swing.yaw)
		rig.set_bone_pose_rotation(torso_id, rig.get_bone_pose_rotation(torso_id).slerp(turn, swing.weight))
		var body_basis := rig.get_bone_global_pose(torso_id).basis
		var rotate := Quaternion(Vector3.LEFT, (body_basis.inverse() * swing.arm_dir).normalized())
		rig.set_bone_pose_rotation(arm, rig.get_bone_pose_rotation(arm).slerp(rotate, swing.weight))
		# The hand lies along local -X. Turn the blade's +Y onto that axis.
		var edge := Quaternion(Vector3.BACK, PI/2)
		weapon.quaternion = Quaternion(Vector3.RIGHT,1.1).slerp(edge,swing.weight)
		return
	if weight <= 0.0:
		if resting_spear and resting_spear.visible:
			var palm := rig.get_bone_global_pose(arm)
			resting_spear.quaternion = (palm.basis.inverse() * Basis(Vector3.RIGHT, 1.1)).orthonormalized().get_rotation_quaternion()
		return
	var torso := rig.find_bone("torso")
	var pull := windup * (1.0 - extension)
	# Retract the shoulder, then lean into the strike.
	var lean := -0.10 * pull + 0.28 * extension
	var twist := -0.36 * pull + 0.24 * extension
	var body := Quaternion(Vector3.UP, twist) * Quaternion(Vector3.RIGHT, lean)
	rig.set_bone_pose_rotation(torso, rig.get_bone_pose_rotation(torso).slerp(body, weight))
	var lift := (1.10 if aerial else 0.18) * pull
	var yaw := 0.85 - 0.45 * pull + 0.98 * extension
	var reach := Quaternion(Vector3.RIGHT, -lift) * Quaternion(Vector3.UP, yaw)
	rig.set_bone_pose_rotation(arm, rig.get_bone_pose_rotation(arm).slerp(reach, weight))

	# Keep the hilt attached to the palm while aiming in character space.
	var hand := rig.get_bone_global_pose(arm)
	var pitch := lerpf(0.30 if aerial else 1.05, 1.57 + atan(height / 1.9), extension)
	var angle := -0.01 if thrust else lerpf(-0.65, 0.30, extension)
	var aim := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, pitch)
	var local := (hand.basis.inverse() * aim).orthonormalized().get_rotation_quaternion()
	var rest := Quaternion(Vector3.RIGHT, 1.1)
	if thrust:
		rest = (hand.basis.inverse() * Basis(Vector3.RIGHT, 1.1)).orthonormalized().get_rotation_quaternion()
	weapon.quaternion = rest.slerp(local, weight)
	var grip := Vector3(-0.2, 0, 0)
	if thrust:
		weapon.position = grip - weapon.quaternion * Vector3.UP * (0.18 * pull + 0.01 * extension) * weight
