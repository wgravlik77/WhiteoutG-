extends Node3D

const UPPER_ARM := 0.57
const FOREARM := 0.53
const THIGH := 0.55
const SHIN := 0.48

var torso: Node3D
var head: Node3D
var jaw: Node3D
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var hands: Array[Node3D] = []
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var feet: Array[Node3D] = []
var stride_phase := 0.0
var effort := 0.0
var sprint := 0.0
var clearance := 0.0
var step_contact := -1

# The motion rig faces -Z, while Yeti's bind pose faces +Z.
var skin_model: Node3D
var skeleton: Skeleton3D
var motion_to_skin := Quaternion.IDENTITY
var skin_links: Array[Dictionary] = []
var skin_hips := -1
var skin_head := -1
var skin_feet := PackedInt32Array()
var ankle_heights := PackedFloat32Array()
var skin_arms: Array[Vector3i] = []


func attach_skin(source: PackedScene) -> void:
	var imported := source.instantiate() as Node3D
	var rig := imported.find_children("*", "Skeleton3D", true, false)
	if rig.is_empty() or rig[0].find_bone("Jaw") < 0 or rig[0].find_bone("Foot_R") < 0:
		imported.free()
		return
	for mesh in find_children("*", "MeshInstance3D", true, false):
		mesh.hide()
		mesh.queue_free()
	skin_model = imported
	skin_model.rotation.y = PI
	skin_model.scale = Vector3.ONE * 1.06
	add_child(skin_model)
	skeleton = rig[0]
	for player in skin_model.find_children("*", "AnimationPlayer", true, false):
		player.stop()
		player.active = false
	motion_to_skin = (skeleton.global_basis.inverse() * global_basis).orthonormalized().get_rotation_quaternion()
	skin_hips = skeleton.find_bone("Hips")
	skin_head = skeleton.find_bone("Head")
	_bind_skin("Spine", torso, 0.42)
	_bind_skin("Chest", torso, 0.82)
	_bind_skin("Neck", head, 0.76)
	_bind_skin("Head", head)
	_bind_skin("Jaw", jaw)
	for index in 2:
		var side := "_L" if index == 0 else "_R"
		_bind_skin("Thigh" + side, hips[index], 1.0, "Shin" + side)
		_bind_skin("Shin" + side, knees[index], 1.0, "Foot" + side)
		_bind_skin("Foot" + side, feet[index])
		_bind_skin("Arm" + side, shoulders[index], 1.0, "Forearm" + side)
		_bind_skin("Forearm" + side, elbows[index], 1.0, "Hand" + side)
		_bind_skin("Hand" + side, hands[index])
		skin_arms.append(Vector3i(skeleton.find_bone("Arm" + side), skeleton.find_bone("Forearm" + side), skeleton.find_bone("Hand" + side)))
		var ankle := skeleton.find_bone("Foot" + side)
		skin_feet.append(ankle)
		ankle_heights.append(skeleton.get_bone_global_rest(ankle).origin.y)
	skin_links.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.bone) < int(b.bone))


func _bind_skin(name: String, joint: Node3D, weight := 1.0, child_name := "") -> void:
	var bone := skeleton.find_bone(name)
	if bone < 0:
		return
	var rest := skeleton.get_bone_global_rest(bone)
	var orientation := rest.basis.get_rotation_quaternion()
	if not child_name.is_empty():
		var child := skeleton.find_bone(child_name)
		var line := (skeleton.get_bone_global_rest(child).origin - rest.origin).normalized()
		orientation = Quaternion(line, motion_to_skin * Vector3.DOWN) * orientation
	skin_links.append({
		"bone": bone, "joint": joint, "weight": weight, "rest": orientation,
		"reference": (global_basis.inverse() * joint.global_basis).orthonormalized().get_rotation_quaternion(),
	})


func _apply_skin(delta: float, crouch: float, airborne: bool, running: bool) -> void:
	if skeleton == null:
		return
	var pelvis := skeleton.get_bone_rest(skin_hips).origin
	pelvis.y += (torso.position.y - 1.25) * 0.66 - sprint * (0.17 if running else 0.0)
	pelvis.x += torso.rotation.z * -0.24
	skeleton.set_bone_pose_position(skin_hips, pelvis)
	var inverse := global_basis.inverse()
	for binding in skin_links:
		var joint: Node3D = binding.joint
		var rotation := (inverse * joint.global_basis).orthonormalized().get_rotation_quaternion()
		var relative: Quaternion = rotation * binding.reference.inverse()
		var converted := motion_to_skin * relative * motion_to_skin.inverse()
		var desired: Quaternion = Quaternion.IDENTITY.slerp(converted, float(binding.weight)) * binding.rest
		var index := int(binding.bone)
		_rotate_skin_bone(index, desired)
	var lift := INF
	for index in skin_feet.size():
		lift = minf(lift, skeleton.get_bone_global_pose(skin_feet[index]).origin.y - ankle_heights[index])
	var weight := 0.0 if airborne else 1.0 - smoothstep(0.35, 0.88, crouch)
	skin_model.position.y = lerpf(skin_model.position.y, clampf(-lift * skin_model.scale.y, -0.28, 0.18) * weight, 1.0 - exp(-delta * 24.0))
	if running:
		var blend := smoothstep(0.38, 0.96, sprint)
		for index in 2:
			var lift_paw := maxf(0.0, -cos(stride_phase + index * PI)) * 0.25
			_place_skin_paw(index, 0.14 + lift_paw, blend)


func _rotate_skin_bone(bone: int, global_rotation: Quaternion) -> void:
	var parent_bone := skeleton.get_bone_parent(bone)
	var parent_pose := skeleton.get_bone_global_pose(parent_bone).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, parent_pose.inverse() * global_rotation)


func _place_skin_paw(index: int, contact_height: float, blend: float) -> void:
	if blend <= 0.0:
		return
	var arm := skin_arms[index]
	var shoulder := skeleton.get_bone_global_pose(arm.x)
	var elbow := skeleton.get_bone_global_pose(arm.y)
	var wrist := skeleton.get_bone_global_pose(arm.z)
	var goal := wrist.origin
	goal.y = lerpf(goal.y, skeleton.to_local(to_global(Vector3.UP * contact_height)).y, blend)
	var upper := shoulder.origin.distance_to(elbow.origin)
	var lower := elbow.origin.distance_to(wrist.origin)
	var reach_limit := upper + lower - 0.008
	var drop := shoulder.origin.y - goal.y
	var across := Vector2(goal.x - shoulder.origin.x, goal.z - shoulder.origin.z)
	across = across.limit_length(sqrt(maxf(0.0, reach_limit * reach_limit - drop * drop)))
	goal.x = shoulder.origin.x + across.x
	goal.z = shoulder.origin.z + across.y
	var reach := clampf(shoulder.origin.distance_to(goal), 0.12, reach_limit)
	var direction := (goal - shoulder.origin).normalized()
	var bend := elbow.origin - shoulder.origin
	bend = (bend - direction * bend.dot(direction)).normalized()
	if bend.is_zero_approx() or direction.is_zero_approx():
		return
	var along := (upper * upper + reach * reach - lower * lower) / (2.0 * reach)
	var supported_elbow := shoulder.origin + direction * along + bend * sqrt(maxf(0.0, upper * upper - along * along))
	var supported_wrist := shoulder.origin + direction * reach
	var upper_swing := Quaternion((elbow.origin - shoulder.origin).normalized(), (supported_elbow - shoulder.origin).normalized())
	var lower_swing := Quaternion((wrist.origin - elbow.origin).normalized(), (supported_wrist - supported_elbow).normalized())
	_rotate_skin_bone(arm.x, upper_swing * shoulder.basis.get_rotation_quaternion())
	_rotate_skin_bone(arm.y, lower_swing * elbow.basis.get_rotation_quaternion())
	_rotate_skin_bone(arm.z, wrist.basis.get_rotation_quaternion())


func face_point() -> Vector3:
	if skeleton != null:
		return skeleton.to_global(skeleton.get_bone_global_pose(skin_head) * Vector3(0.0, 0.075, 0.10))
	return head.to_global(Vector3(0.0, -0.025, -0.24))


func foot_point(index: int) -> Vector3:
	if skeleton != null:
		return skeleton.to_global(skeleton.get_bone_global_pose(skin_feet[index]).origin)
	return feet[index].global_position


func pose(delta: float, speed: float, running: bool, crouch: float, gate_progress: float, throw_progress := -1.0, capture := -1.0, batter := -1.0, pounce := -1.0) -> void:
	var windup := gate_progress >= 2.12 and gate_progress < 3.14
	var throwing := throw_progress >= 0.0
	var striking := batter >= 0.0
	var stroke := fposmod(batter + 0.18, 0.66)
	var raised := smoothstep(0.08, 0.58, stroke) if striking else 0.0
	var lunging := pounce >= 0.0
	sprint = move_toward(sprint, float(running and not windup and not throwing and not lunging), delta * (4.9 if running else 2.7))
	clearance = move_toward(clearance, crouch, delta * 4.7)
	var low := maxf(sprint, clearance)
	var gait := smoothstep(0.0, 1.0, low)
	effort = move_toward(effort, clampf(speed / 2.3, 0.0, 1.0), delta * 4.9)
	var step_unevenness := (1.0 - gait) * 0.22
	var previous_stride := stride_phase + (1.0 - cos(stride_phase)) * step_unevenness
	var prior_step := floori(previous_stride / PI)
	stride_phase = fposmod(stride_phase + speed * delta * lerpf(2.85, 1.89, sprint), TAU)
	var uneven := stride_phase + (1.0 - cos(stride_phase)) * step_unevenness
	var next_step := floori(uneven / PI)
	step_contact = next_step if speed > 0.35 and next_step != prior_step and not lunging and not throwing and not striking and not windup and capture < 0.0 else -1
	var limp := effort * (1.0 - gait)
	var load_left := maxf(0.0, -sin(uneven))
	var weight_drop := exp(-pow(fposmod(uneven / PI, 1.0) / 0.23, 2.0)) * limp
	var bob := absf(sin(uneven)) * effort * lerpf(0.028, 0.080, gait) - load_left * limp * 0.11 - weight_drop * 0.035
	torso.position.y = lerpf(1.25, 0.78, gait) + bob
	torso.rotation.x = lerpf(-0.24, -1.31, gait) + sin(uneven) * effort * 0.053
	torso.rotation.z = (0.028 + load_left * 0.15 - maxf(0.0, sin(uneven)) * 0.07) * (1.0 - gait)
	head.rotation.x = lerpf(0.05, 1.03, gait)
	jaw.rotation.x = -0.09 - sprint * 0.32 - (0.54 if windup else 0.0)
	var grab := smoothstep(0.0, 0.45, throw_progress)
	var heave := smoothstep(0.61, 1.19, throw_progress)
	var release := smoothstep(1.18, 2.0, throw_progress)
	var brace := grab * (1.0 - heave)
	var reaching := smoothstep(0.05, 0.45, capture)
	var ripping := smoothstep(0.43, 0.72, capture) * (1.0 - smoothstep(0.80, 1.04, capture))
	var holding := smoothstep(0.82, 1.55, capture)
	var bite := (exp(-pow((capture - 1.93) * 10.0, 2.0)) + exp(-pow((capture - 2.39) * 12.0, 2.0))) * holding
	torso.position.y -= 0.27 * brace
	torso.rotation.x += -0.48 * brace + 0.32 * heave * (1.0 - release)
	jaw.rotation.x -= 0.32 * grab * (1.0 - release)
	if striking:
		torso.rotation.x += raised * 0.34 - 0.23
		jaw.rotation.x -= 0.31 + raised * 0.22
	if capture >= 0.0:
		torso.rotation.x += -0.30 * reaching + 0.21 * ripping - 0.17 * bite
		head.rotation.x += 0.19 * holding - 0.25 * bite
		jaw.rotation.x -= (0.65 - 0.59 * bite) * holding
	var launch := smoothstep(0.07, 0.25, pounce)
	var pin := smoothstep(0.32, 0.52, pounce)
	if lunging:
		var prepare := smoothstep(0.0, 0.075, pounce) * (1.0 - launch)
		torso.position.y = lerpf(1.18 - prepare * 0.25, 0.65, pin)
		torso.rotation.x = -0.33 - 0.76 * launch - 0.18 * pin
		torso.rotation.z = 0.09 * (1.0 - pin)
		head.rotation.x = 0.48 + pin * 0.30
		jaw.rotation.x = -0.35 - 0.54 * launch + sin(pounce * 17.0) * 0.08 * pin
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		var leg_phase := uneven + index * PI
		var limp_stride := 1.0 - limp * (0.40 if index == 0 else 0.0)
		var cycle := fposmod(leg_phase / TAU, 1.0)
		var stance := lerpf(0.74 if index == 0 else 0.59, 0.52, gait)
		var swing := smoothstep(stance, 1.0, cycle)
		var leg_sweep := (cycle / stance * 2.0 - 1.0 if cycle < stance else 1.0 - swing * 2.0) * effort * limp_stride
		var leg_lift := sin(PI * swing) * effort * limp_stride
		hips[index].position.y = lerpf(1.13, 0.78, gait) + bob * 0.5 - brace * 0.17
		_place_limb(hips[index], knees[index], feet[index], Vector3(
			side * 0.245, 0.128 + leg_lift * lerpf(0.19, 0.29, gait),
			lerpf(0.08, 0.44, gait) + leg_sweep * lerpf(0.36, 0.53, gait)),
			THIGH, SHIN, 1.0, leg_lift * 0.24)

		if lunging:
			hips[index].rotation.x = lerpf(0.08 + index * 0.28, 0.69, pin) - launch * 0.20
			knees[index].rotation.x = -0.49 - 0.67 * pin
			feet[index].rotation.x = 0.16
			var paw := Vector3(side * (0.50 - pin * 0.08), 1.09 - pin * 0.74, -0.38 - launch * 0.70 + pin * 0.20)
			_place_limb(shoulders[index], elbows[index], hands[index], paw, UPPER_ARM, FOREARM, -1.0, 0.17)
			continue
		if windup:
			var strike := smoothstep(2.70, 3.04, gate_progress)
			shoulders[index].rotation.x = lerpf(-2.15, -0.69, strike)
			elbows[index].rotation.x = lerpf(-0.32, 0.14, strike)
			hands[index].rotation.x = 0.16
			continue
		if throwing:
			shoulders[index].rotation.x = lerpf(-0.92 * grab - 1.58 * heave, 0.10, release)
			elbows[index].rotation.x = lerpf(-0.24 * brace + 0.19 * heave, 0.14, release)
			hands[index].rotation.x = 0.08 + 0.22 * brace
			continue
		if capture >= 0.0:
			var grip_at := Vector3(
				side * 0.39,
				lerpf(0.67, 1.13, reaching) + 0.31 * holding - 0.07 * bite + ripping * 0.16,
				lerpf(-0.25, -0.98, reaching) + 0.24 * holding + ripping * 0.27 * side)
			_place_limb(shoulders[index], elbows[index], hands[index], grip_at,
				UPPER_ARM, FOREARM, -1.0, 0.29 + 0.11 * bite)
			continue
		if striking:
			shoulders[index].rotation.x = lerpf(-0.96, -2.15, raised)
			elbows[index].rotation.x = -0.18 - raised * 0.45
			hands[index].rotation.x = 0.21
			continue
		var arm_sweep := -leg_sweep
		shoulders[index].rotation.x = 0.10 + arm_sweep * 0.27
		elbows[index].rotation.x = 0.14
		hands[index].rotation.x = 0.05
		if gait < 0.001:
			continue
		var arm_lift := maxf(0.0, -cos(leg_phase)) * effort
		var paw := Vector3(side * 0.51, 0.118 + arm_lift * 0.235, -0.84 + arm_sweep * 0.51)
		var hanging := to_local(hands[index].global_position)
		_place_limb(shoulders[index], elbows[index], hands[index], hanging.lerp(paw, gait),
			UPPER_ARM, FOREARM, -1.0, lerpf(0.15, 1.14 + arm_lift * 0.24, gait))
	var four_limbs := (running or sprint > 0.38) and not lunging and not throwing and not windup and capture < 0.0
	_apply_skin(delta, gait, lunging and pounce < 0.47, four_limbs)


func _place_limb(upper: Node3D, lower: Node3D, end: Node3D, anchor: Vector3,
		upper_length: float, lower_length: float, bend: float, end_pitch: float) -> void:
	var parent := upper.get_parent() as Node3D
	var target := parent.to_local(to_global(anchor)) - upper.position
	var reach := clampf(Vector2(target.y, target.z).length(), absf(upper_length - lower_length) + 0.003, upper_length + lower_length - 0.003)
	var upper_curve := acos(clampf((upper_length * upper_length + reach * reach - lower_length * lower_length) / (2.0 * upper_length * reach), -1.0, 1.0))
	var knee_curve := acos(clampf((upper_length * upper_length + lower_length * lower_length - reach * reach) / (2.0 * upper_length * lower_length), -1.0, 1.0))
	upper.rotation.x = atan2(-target.z, -target.y) + bend * upper_curve
	lower.rotation.x = -bend * (PI - knee_curve)
	end.rotation.x = end_pitch - parent.rotation.x - upper.rotation.x - lower.rotation.x
