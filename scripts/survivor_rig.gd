extends Node3D

const THIGH := 0.40
const SHIN := 0.38
const UPPER_ARM := 0.28
const FOREARM := 0.25

var torso: Node3D
var hips: Array[Node3D] = []
var knees: Array[Node3D] = []
var boots: Array[Node3D] = []
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []
var phase := 0.0
var effort := 0.0
var run := 0.0
var local_motion := Vector3.ZERO
var step_side := -1


static func stride_length(speed: float) -> float:
	return lerpf(1.29, 1.73, smoothstep(3.75, 5.7, speed))


func pose(delta: float, velocity: Vector3, grounded: bool, seated: bool, carrying: bool,
	holding_tool: bool, pry: float, knocked: float, step_phase := -1.0) -> void:
	var blend := 1.0 - exp(-delta * 13.0)
	local_motion = local_motion.lerp(velocity, blend)
	var speed := Vector2(local_motion.x, local_motion.z).length()
	effort = lerpf(effort, smoothstep(0.14, 2.8, speed) if grounded and not seated else 0.0, blend)
	run = lerpf(run, smoothstep(3.75, 5.7, speed) if not carrying else 0.0, blend)
	var stride := stride_length(speed)
	var previous_contact := floori(phase * 2.0)
	phase = step_phase if step_phase >= 0.0 else fposmod(phase + speed * delta / stride if grounded and not seated else phase, 1.0)
	var contact := floori(phase * 2.0)
	step_side = contact if grounded and not seated and speed > 0.6 and contact != previous_contact else -1
	var advance := Vector2(local_motion.x, local_motion.z).normalized()
	var sway := sin(phase * TAU)
	var heel_load := exp(-pow(fposmod(phase * 2.0, 1.0) / 0.17, 2.0))
	var bob := (cos(phase * TAU * 2.0) * lerpf(0.013, 0.021, run) - heel_load * 0.021) * effort
	torso.position.x = sway * effort * 0.023
	torso.position.y = lerpf(0.825, 0.77, effort) + bob
	torso.rotation = Vector3(effort * (-0.09 - run * 0.15) * -advance.y, 0.13 * sway * effort,
		effort * (advance.x * -0.13 + 0.055 * sway))
	var stance := lerpf(0.64, 0.52, run)
	for index in 2:
		var side := float(index * 2 - 1)
		var cycle := fposmod(phase + 0.5 * index, 1.0)
		var step := smoothstep(stance, 1.0, cycle)
		var trail := cycle / stance - 0.5 if cycle < stance else 0.5 - step
		var span := stride * stance * effort
		var lifted := sin(PI * step) * effort * lerpf(0.115, 0.25, run)
		var support := clampf(cycle / stance, 0.0, 1.0)
		var roll_on_ground := lerpf(0.19, 0.0, smoothstep(0.0, 0.22, support)) - smoothstep(0.71, 1.0, support) * 0.29
		var foot_pitch := (roll_on_ground if cycle < stance else lerpf(-0.29, 0.19, step)) * effort
		hips[index].position.y = torso.position.y
		hips[index].rotation.z = trail * advance.x * effort * 0.59
		var foot_y := 0.088 + lifted
		var foot_z := 0.012 - advance.y * trail * span
		if grounded and not seated and knocked < 0.01 and speed > 0.35:
			var foot_x := hips[index].position.x + hips[index].rotation.z * THIGH
			foot_y += _sole_height(foot_x, foot_z)
			foot_y += absf(sin(foot_pitch)) * (0.19 if foot_pitch < 0.0 else 0.066)
		_place_knee(index, foot_y, foot_z, foot_pitch)
		if not grounded and not seated:
			hips[index].rotation.x = lerpf(0.18, 0.60, float(index))
			knees[index].rotation.x = -0.86
			boots[index].rotation.x = 0.18
		if seated:
			hips[index].rotation.x = 1.43
			knees[index].rotation.x = -1.51
			boots[index].rotation.x = 0.06
		var swing := sin(cycle * TAU) * effort
		var shoulder_pitch := -advance.y * swing * lerpf(0.46, 0.85, run)
		var elbow_pitch := 0.23 + effort * 0.34 + run * 0.58 + maxf(0.0, shoulder_pitch * 0.32)
		if seated:
			shoulder_pitch = 0.36
			elbow_pitch = 0.62
		elif carrying:
			shoulder_pitch = 1.37 + swing * 0.12
			elbow_pitch = 0.87
		elif holding_tool and (index == 1 or pry >= 0.0):
			shoulder_pitch = 0.38 if pry < 0.0 else 0.90 + pry * 0.66
			elbow_pitch = 0.40 if pry < 0.0 else 0.57 + pry * 0.45
		shoulders[index].rotation.x = lerpf(shoulders[index].rotation.x, lerpf(shoulder_pitch, 1.35, knocked), blend)
		shoulders[index].rotation.z = side * lerpf(0.13 + run * 0.075, 0.62, knocked)
		elbows[index].rotation.x = lerpf(elbows[index].rotation.x, elbow_pitch, blend)
		wrists[index].rotation.x = lerpf(wrists[index].rotation.x, -0.10 - shoulder_pitch * 0.16 - swing * 0.10, blend)


func _sole_height(x: float, z: float) -> float:
	var at := Vector3(x, 0.0, z)
	var probe := PhysicsRayQueryParameters3D.create(to_global(at + Vector3.UP * 0.36), to_global(at - Vector3.UP * 0.42), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(probe)
	if hit.is_empty() or hit.normal.y < 0.52:
		return 0.0
	return clampf(to_local(hit.position).y + 0.035, -0.19, 0.24)


func _place_knee(index: int, height: float, forward: float, ankle: float) -> void:
	var drop := height - hips[index].position.y
	var reach := clampf(Vector2(drop, forward).length(), 0.12, THIGH + SHIN - 0.006)
	var thigh_angle := acos(clampf((THIGH * THIGH + reach * reach - SHIN * SHIN) / (2.0 * THIGH * reach), -1.0, 1.0))
	var knee_angle := PI - acos(clampf((THIGH * THIGH + SHIN * SHIN - reach * reach) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	hips[index].rotation.x = atan2(-forward, -drop) + thigh_angle
	knees[index].rotation.x = -knee_angle
	boots[index].rotation.x = ankle - hips[index].rotation.x - knees[index].rotation.x
