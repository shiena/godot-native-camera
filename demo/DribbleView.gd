extends Control

var advanced := false
var height_ratio := 0.0
var squash := 0.0

const COURT := Color("#bc8153")
const MARKING := Color("#f4deba")
const BALL := Color("#ec7936")
const SEAM := Color("#65341e")


func _draw() -> void:
	var center := size * 0.5
	var unit := minf(size.x, size.y)
	var height := clampf(height_ratio, 0.0, 1.0)
	var scale_y := 1.0 - squash
	var radius := unit * 0.105
	var position_on_screen: Vector2
	if advanced:
		# The viewer looks down. The floor stays fixed behind the ball.
		draw_rect(Rect2(Vector2.ZERO, size), COURT)
		draw_line(Vector2(0, center.y), Vector2(size.x, center.y), MARKING, 2.0, true)
		draw_arc(center, unit * 0.36, 0.0, TAU, 80, MARKING, 2.0, true)
		var shadow_center := center + Vector2(0.06, 0.045) * unit * height
		draw_circle(shadow_center, radius * (1.0 + height * 0.16),
				Color(0.12, 0.07, 0.03, 0.48 - height * 0.23), true, -1.0, true)
		# Perspective magnification increases as the ball approaches the viewer.
		radius /= 1.0 - 0.68 * height
		position_on_screen = center - Vector2(0.015, 0.04) * unit * height
	else:
		var floor_y := size.y - 8.0
		draw_rect(Rect2(0, floor_y, size.x, 8.0), COURT)
		draw_line(Vector2(0, floor_y), Vector2(size.x, floor_y), MARKING, 2.0, true)
		position_on_screen = Vector2(center.x, lerpf(floor_y - radius * scale_y, radius, height))

	draw_set_transform(position_on_screen, 0.0, Vector2(radius / scale_y, radius * scale_y))
	draw_circle(Vector2.ZERO, 1.0, BALL, true, -1.0, true)
	draw_arc(Vector2.ZERO, 1.0, 0.0, TAU, 64, SEAM, 0.04, true)
	draw_line(Vector2.LEFT, Vector2.RIGHT, SEAM, 0.055, true)
	draw_line(Vector2.UP, Vector2.DOWN, SEAM, 0.055, true)
	for side in [-1.0, 1.0]:
		var seam := PackedVector2Array()
		for i in range(25):
			var angle := PI * i / 24.0
			seam.append(Vector2(float(side) * 0.52 * sin(angle), cos(angle)))
		draw_polyline(seam, SEAM, 0.045, true)
