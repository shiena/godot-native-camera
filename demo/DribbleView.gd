extends Control

var playing := false
var advanced := false
var height_ratio := 0.0
var squash := 0.0

const COURT := Color("#53c7b1")
const MARKING := Color("#fff1bf")
const BALL := Color("#ff823e")
const SEAM := Color("#40224d")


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
		radius = unit * (0.20 if playing else 0.14)
		var shadow_center := center + Vector2(0.06, 0.045) * unit * height
		draw_circle(shadow_center, radius * (1.0 + height * 0.16),
				Color(0.12, 0.07, 0.03, 0.48 - height * 0.23), true, -1.0, true)
		# Perspective magnification increases as the ball approaches the viewer.
		radius /= 1.0 - 0.67 * height
		# Leave room for horizontal squash at the nearest point.
		radius = minf(radius, unit * 0.46 * scale_y)
		position_on_screen = center - Vector2(0.015, 0.04) * unit * height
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

	draw_set_transform(position_on_screen, 0.0, Vector2(radius / scale_y, radius * scale_y))
	draw_circle(Vector2.ZERO, 1.0, BALL)
	draw_arc(Vector2.ZERO, 1.0, 0.0, TAU, 64, SEAM, 0.04, true)
	draw_arc(Vector2.ZERO, 0.83, 3.62, 4.53, 20, Color("#ffd585"), 0.085, true)
	draw_line(Vector2.LEFT, Vector2.RIGHT, SEAM, 0.055, true)
	draw_line(Vector2.UP, Vector2.DOWN, SEAM, 0.055, true)
	for side in [-1.0, 1.0]:
		var seam := PackedVector2Array()
		for i in range(25):
			var angle := PI * i / 24.0
			seam.append(Vector2(float(side) * 0.52 * sin(angle), cos(angle)))
		draw_polyline(seam, SEAM, 0.045, true)
