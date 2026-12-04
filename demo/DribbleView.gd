extends Control

var playing := false
var advanced := false
var height_ratio := 0.0
var squash := 0.0

const COURT := Color("#53c7b1")
const MARKING := Color("#fff1bf")
const BALL := Color("#ff823e")
var _ball := ColorRect.new()
var _ball_material := ShaderMaterial.new()


func set_spin_angle(angle: float) -> void:
	_ball_material.set_shader_parameter("spin_angle", angle)


func _ready() -> void:
	_ball_material.shader = preload("res://Basketball.gdshader")
	_ball.material = _ball_material
	_ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ball)


func _draw() -> void:
	var center := size * 0.5
	var unit := minf(size.x, size.y)
	var height := clampf(height_ratio, 0.0, 1.0)
	var scale_y := 1.0 - squash
	var radius := unit * (0.36 if playing else 0.22)
	radius = minf(radius, unit * 0.46 * scale_y)
	var position_on_screen: Vector2
	if advanced:
		# The viewer looks down. The floor stays fixed behind the ball.
		draw_rect(Rect2(Vector2.ZERO, size), COURT)
		draw_rect(Rect2(Vector2.ONE * 10, size - Vector2.ONE * 20), MARKING, false, 2.0)
		draw_line(Vector2(0, center.y), Vector2(size.x, center.y), MARKING, 2.0, true)
		draw_arc(center, unit * 0.36, 0.0, TAU, 80, MARKING, 2.0, true)
		# Project the rebound from a small floor footprint toward the player's hand.
		var reach := clampf(height / 0.95, 0.0, 1.0)
		var floor_radius := unit * 0.105
		var landing := center + Vector2(0.0, -0.12 * unit)
		var shadow_center := landing + Vector2(0.09, 0.045) * unit * reach
		draw_circle(shadow_center, floor_radius * (1.0 + 0.30 * reach),
				Color(0.12, 0.07, 0.03, 0.48 - reach * 0.27), true, -1.0, true)
		radius = lerpf(floor_radius, unit * 0.46, pow(reach, 1.35))
		radius = minf(radius, unit * 0.46 * scale_y)
		position_on_screen = landing + Vector2.DOWN * unit * 0.22 * reach
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#534397"))
		# The stepped bleachers and backboard establish the side-on perspective.
		for tier in range(3):
			var top := size.y * (0.46 + tier * 0.13)
			draw_rect(Rect2(0, top, size.x, size.y * 0.13), Color("#41367d").lightened(tier * 0.035))
			draw_line(Vector2(0, top), Vector2(size.x, top), Color("#8270c0"), 2.0)
		var board := Rect2(size.x * 0.72, size.y * 0.11, unit * 0.25, unit * 0.16)
		draw_rect(board, MARKING)
		draw_rect(board.grow(-3), Color("#8973ca"))
		var rim := board.get_center() + Vector2(0, board.size.y * 0.35)
		for i in range(5):
			var x := (i - 2) * unit * 0.026
			draw_line(rim + Vector2(x, 0), rim + Vector2(x * 0.65, unit * 0.06), MARKING, 2.0)
		draw_line(rim - Vector2(unit * 0.065, 0), rim + Vector2(unit * 0.065, 0), BALL, 4.0)
		var floor_y := size.y * 0.86
		draw_rect(Rect2(0, floor_y, size.x, size.y - floor_y), COURT)
		draw_line(Vector2(0, floor_y), Vector2(size.x, floor_y), MARKING, 2.0, true)
		position_on_screen = Vector2(center.x, lerpf(floor_y - radius * scale_y, radius, height))

	_ball.size = 2.0 * radius * Vector2(1.0 / scale_y, scale_y)
	_ball.position = position_on_screen - _ball.size * 0.5
