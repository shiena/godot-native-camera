#
# © 2026-present https://github.com/cengiz-pz
#

extends Node

@onready var camera_node: NativeCamera = $NativeCamera
@onready var facing_label: Label = %FacingValueLabel
@onready var camera_texture_rect: TextureRect = %CameraTextureRect
@onready var cameras_option_button: OptionButton = %CamerasOB
@onready var rotation_slider: HSlider = %RotationHBC/RotationHSlider
@onready var rotation_label: Label = %RotationHBC/ValueLabel
@onready var auto_upright_cb: CheckButton = %AutoUprightCB
@onready var grayscale_check_button: CheckButton = %GrayscaleCB
@onready var horizontal_mirror_cb: CheckButton = %HorizontalMirrorCB
@onready var vertical_mirror_cb: CheckButton = %VerticalMirrorCB
@onready var frame_skip_slider: HSlider = %FrameSkipHBC/SkipHSlider
@onready var frame_skip_label: Label = %FrameSkipHBC/ValueLabel
@onready var request_permission_button := %PermissionButton as Button
@onready var get_cameras_button := %GetButton as Button
@onready var start_camera_button := %StartButton as Button
@onready var stop_camera_button := %StopButton as Button
@onready var _label := %RichTextLabel as RichTextLabel

var _cameras: Dictionary[String, CameraInfo]
var _camera_texture: ImageTexture = null



const Dribble := preload("res://Dribble.gd")

var game := Dribble.new()
@onready var mode: OptionButton = %DribbleMode
@onready var score: Label = %DribbleScore
@onready var notice: Label = %CameraNotice
var _has_depth := false
var _permission_pending := false
var _permission_granted := false
var _depth_active := false
var _court := preload("res://DribbleView.gd").new()


func _ready() -> void:
	mode.add_item("Easy")
	mode.add_item("Advanced")
	mode.item_selected.connect(_on_mode_selected)
	mode.hide()
	score.hide()
	camera_texture_rect.add_child(_court)
	_court.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_court.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_court.height_ratio = 0.53
	camera_node.depth_frame_available.connect(_on_depth_frame)
	camera_node.depth_unavailable.connect(_on_depth_unavailable)
	if camera_node.has_camera_permission():
		_on_native_camera_camera_permission_granted()
	else:
		_set_notice("CAMERA_PERMISSION_REASON")
		request_permission_button.disabled = false
		if OS.has_feature("ios") or OS.has_feature("android"):
			_on_permission_button_pressed.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_refresh_camera_permission.call_deferred()


func _refresh_camera_permission() -> void:
	var granted := camera_node.has_camera_permission()
	if granted and not _permission_granted:
		_on_native_camera_camera_permission_granted()
	elif not granted and _permission_granted:
		if not stop_camera_button.disabled:
			_on_stop_button_pressed()
		_on_native_camera_camera_permission_denied()
		_set_notice("CAMERA_PERMISSION_REASON")
		_on_permission_button_pressed()


func _on_permission_button_pressed() -> void:
	if _permission_pending or _permission_granted:
		return
	_permission_pending = true
	request_permission_button.disabled = true
	camera_node.request_camera_permission()


func _on_get_button_pressed() -> void:
	_show_cameras(camera_node.get_all_cameras())


func _show_cameras(__cameras_array: Array[CameraInfo]) -> void:
	_cameras.clear()
	cameras_option_button.clear()
	_has_depth = false
	var preferred := 0
	for __camera_info in __cameras_array:
		_cameras[__camera_info.get_camera_id()] = __camera_info
		_print_to_screen(
			(
				"Camera %s: front-facing?=%s, sensorOrientation=%d"
				% [
					__camera_info.get_camera_id(),
					str(__camera_info.is_front_facing()),
					__camera_info.get_sensor_orientation()
				]
			)
		)
		_print_to_screen("Available output sizes:")
		for __size: FrameSize in __camera_info.get_output_sizes():
			_print_to_screen("[%d,%d]" % [__size.get_width(), __size.get_height()])
		if __camera_info.supports_depth():
			if not _has_depth or __camera_info.is_front_facing():
				preferred = cameras_option_button.item_count
			_has_depth = true
		cameras_option_button.add_item(__camera_info.get_camera_id())

	start_camera_button.disabled = _cameras.is_empty()
	stop_camera_button.disabled = true
	if _cameras.is_empty():
		facing_label.text = ""
		_set_notice("CAMERA_NOT_FOUND")
	else:
		cameras_option_button.select(preferred)
		_update_selected_camera_info(cameras_option_button.get_item_text(preferred))


func _set_notice(message: String) -> void:
	notice.text = message
	notice.visible = not message.is_empty()


func _on_cameras_ob_item_selected(index: int) -> void:
	_update_selected_camera_info(cameras_option_button.get_item_text(index))


func _update_selected_camera_info(camera_id: String) -> void:
	if _cameras.has(camera_id):
		var __selected_camera: CameraInfo = _cameras[camera_id]
		if not _has_depth:
			_set_notice("DRIBBLE_DEPTH_UNSUPPORTED")
		elif not __selected_camera.supports_depth():
			_set_notice("DRIBBLE_SELECT_DEPTH_CAMERA")
		elif not __selected_camera.is_front_facing():
			_set_notice("DRIBBLE_REAR_CAMERA")
		else:
			_set_notice("")
		if __selected_camera.supports_depth():
			frame_skip_slider.value = 0
		if __selected_camera.is_front_facing():
			facing_label.text = "FRONT"
		else:
			facing_label.text = "BACK"
		if __selected_camera.supports_depth():
			facing_label.text += " + Depth"
	else:
		_print_to_screen("Camera %d not found" % camera_id, true)


func _on_rotation_h_slider_value_changed(value: float) -> void:
	rotation_label.text = str(int(value))


func _on_skip_h_slider_value_changed(value: float) -> void:
	frame_skip_label.text = str(int(value))


func _on_start_button_pressed() -> void:
	var __camera_id: String = cameras_option_button.get_item_text(cameras_option_button.get_selected_id())
	_depth_active = _cameras[__camera_id].supports_depth()
	_set_play_layout(_depth_active)
	_court.visible = _depth_active
	mode.visible = _depth_active
	score.visible = _depth_active
	game.reset(mode.selected == 1)
	start_camera_button.disabled = true
	stop_camera_button.disabled = false
	get_cameras_button.disabled = true
	cameras_option_button.disabled = true
	camera_node.start(
		(
			camera_node
			. create_feed_request()
			. set_camera_id(__camera_id)
			. set_depth_enabled(_depth_active)
			. set_frames_to_skip(int(frame_skip_slider.value))
			. set_rotation(int(rotation_slider.value))
			. set_auto_upright(auto_upright_cb.button_pressed)
			. set_grayscale(grayscale_check_button.button_pressed)
			. set_mirror_horizontal(horizontal_mirror_cb.button_pressed)
			. set_mirror_vertical(vertical_mirror_cb.button_pressed)
		)
	)
	_print_to_screen(
		(
			"Camera started [id: %s, rot: %.1f, gray?:%s]"
			% [__camera_id, rotation_slider.value, grayscale_check_button.button_pressed]
		)
	)


func _set_play_layout(playing: bool) -> void:
	%GameTitle.visible = not playing
	%SettingsToggle.visible = not playing
	%Settings.visible = not playing and %SettingsToggle.button_pressed
	start_camera_button.visible = not playing
	camera_texture_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL if playing else Control.SIZE_SHRINK_BEGIN
	camera_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE if playing else TextureRect.EXPAND_FIT_WIDTH
	_court.set_spin_angle(0.0)
	_court.playing = playing
	_court.queue_redraw()


func _on_stop_button_pressed() -> void:
	_set_play_layout(false)
	_court.advanced = false
	_depth_active = false
	_court.visible = true
	_court.height_ratio = 0.53
	_court.squash = 0.0
	_court.queue_redraw()
	mode.hide()
	score.hide()
	start_camera_button.disabled = false
	stop_camera_button.disabled = true
	get_cameras_button.disabled = false
	cameras_option_button.disabled = false
	camera_node.stop()
	# Clear the texture visually so we know it stopped
	camera_texture_rect.texture = null
	_camera_texture = null
	_print_to_screen("Camera stopped")


func _on_native_camera_frame_available(a_info: FrameInfo) -> void:
	var image: Image = a_info.get_image()
	if image.is_empty():
		_print_to_screen("Received empty image!", true)
		return

	# Force execution on main thread
	call_deferred("_update_texture", image)


func _on_native_camera_camera_permission_granted() -> void:
	_permission_pending = false
	if _permission_granted:
		return
	_permission_granted = true
	request_permission_button.hide()
	_print_to_screen("Camera permission granted")
	get_cameras_button.disabled = false
	_on_get_button_pressed()


func _on_native_camera_camera_permission_denied() -> void:
	_permission_pending = false
	_permission_granted = false
	get_cameras_button.disabled = true
	start_camera_button.disabled = true
	stop_camera_button.disabled = true
	cameras_option_button.clear()
	_cameras.clear()
	facing_label.text = ""
	request_permission_button.show()
	_set_notice("CAMERA_PERMISSION_REQUIRED")
	_print_to_screen("Camera permission denied")
	request_permission_button.disabled = false


func _update_texture(image: Image) -> void:
	if _camera_texture == null:
		_camera_texture = ImageTexture.create_from_image(image)
		camera_texture_rect.texture = _camera_texture
	else:
		_camera_texture.update(image)


func _print_to_screen(a_message: String, a_is_error: bool = false) -> void:
	if a_is_error:
		_label.push_color(Color.CRIMSON)

	_label.add_text("%s\n\n" % a_message)

	if a_is_error:
		_label.pop()
		printerr("Demo app:: " + a_message)
	else:
		print("Demo app:: " + a_message)

	_label.scroll_to_line(_label.get_line_count() - 1)


func _on_depth_frame(samples: PackedFloat32Array, width: int, height: int) -> void:
	if not _depth_active:
		return
	game.sample(_center_distance_meters(samples, width, height), Time.get_ticks_usec())


func _on_depth_unavailable() -> void:
	_set_play_layout(false)
	_depth_active = false
	_court.hide()
	mode.hide()
	score.hide()
	_set_notice("CAMERA_DEPTH_UNAVAILABLE")
	_print_to_screen("Depth unavailable for this camera.", true)


func _on_mode_selected(index: int) -> void:
	game.reset(index == 1)


func _physics_process(delta: float) -> void:
	if not _depth_active:
		return
	var impact := game.step(delta)
	_court.set_spin_angle(game.spin_angle)
	if impact > 0.0:
		Input.vibrate_handheld(roundi(lerpf(15.0, 45.0, impact)), impact)
	_court.advanced = mode.selected == 1
	_court.height_ratio = game.height
	_court.squash = game.squash
	_court.queue_redraw()
	score.text = "Streak: %d" % game.streak
	if game.waiting:
		score.text += "  ·  Push to start"


## Estimates the distance to an object held at the center of the lens.
## Returns NAN if fewer than half the samples in the central fifth are valid.
## The result is in meters and includes any surface in that area.
static func _center_distance_meters(samples: PackedFloat32Array, width: int, height: int) -> float:
	if width < 5 or height < 5 or samples.size() != width * height:
		return NAN

	var distances := PackedFloat32Array()
	for row in range(5):
		var y := int(height * (0.42 + row * 0.04))
		for column in range(5):
			var x := int(width * (0.42 + column * 0.04))
			var distance := samples[y * width + x]
			if is_finite(distance) and distance > 0.0:
				distances.append(distance)

	if distances.size() < 13:
		return NAN
	distances.sort()
	var middle := distances.size() >> 1
	if distances.size() % 2 == 0:
		return (distances[middle - 1] + distances[middle]) * 0.5
	return distances[middle]
