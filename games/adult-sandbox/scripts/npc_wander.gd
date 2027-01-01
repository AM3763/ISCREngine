extends CharacterBody3D

var _timer: float = 0.0
var _dir: Vector3 = Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_pick_dir()


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_pick_dir()
	velocity.x = _dir.x * 1.6
	velocity.z = _dir.z * 1.6
	velocity.y = 0.0
	move_and_slide()
	var limit := 20.0
	position.x = clampf(position.x, -limit, limit)
	position.z = clampf(position.z, -limit, limit)
	position.y = 0.05


func _pick_dir() -> void:
	_timer = _rng.randf_range(1.4, 3.6)
	if _rng.randf() < 0.25:
		_dir = Vector3.ZERO
	else:
		_dir = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()
