extends RefCounted

const GRAVITY := 5.5
const CONTACT_HEIGHT := 0.55
const PRESS_DISTANCE := 0.30
const RELEASE_DISTANCE := 0.35

const SPIN_PER_HEIGHT := PI / 14.0

var spin_angle := 0.0
var height := 0.75
var streak := 0
var waiting := false
var squash := 0.0
var _advanced := false
var _velocity := 0.0
var _armed := false
var _previous_distance := NAN
var _previous_time := 0


func reset(advanced: bool) -> void:
	spin_angle = 0.0
	_advanced = advanced
	height = 0.75
	_velocity = 0.0
	waiting = advanced
	streak = 0
	squash = 0.0
	_armed = false
	_previous_distance = NAN
	_previous_time = 0


func sample(distance: float, time_usec: int) -> void:
	var elapsed := (time_usec - _previous_time) * 0.000001
	if not is_finite(distance) or elapsed > 0.25:
		_previous_distance = NAN
		_armed = false
	if distance >= RELEASE_DISTANCE and distance <= 0.50:
		_armed = true
	if _armed and distance <= PRESS_DISTANCE and is_finite(_previous_distance) and elapsed > 0.0:
		var speed := (_previous_distance - distance) / elapsed
		if speed > 0.10:
			_armed = false
			if not _advanced or waiting or (height >= CONTACT_HEIGHT and _velocity > 0.0):
				waiting = false
				_velocity = -clampf(speed * 2.0, 0.8, 2.8)
				squash = 0.22
				streak += 1
	_previous_time = time_usec
	_previous_distance = distance


## Returns normalized impact strength only on the physics tick that hits the floor.
func step(delta: float) -> float:
	squash = move_toward(squash, 0.0, delta * 1.8)
	if waiting:
		return 0.0
	var was_rising := _velocity > 0.0
	_velocity -= GRAVITY * delta
	var next_height := maxf(0.0, height + _velocity * delta)
	spin_angle = fmod(spin_angle + absf(next_height - height) * SPIN_PER_HEIGHT, TAU)
	height = next_height
	if _advanced and was_rising and _velocity <= 0.0:
		waiting = true
		height = 0.75
		streak = 0
		return 0.0
	if height > 0.0:
		return 0.0
	height = 0.0
	var impact := clampf(absf(_velocity) / 4.0, 0.0, 1.0)
	_velocity = clampf(absf(_velocity) * 0.87, 2.85, 3.25)
	squash = 0.28 * impact
	return impact
