extends CanvasLayer

enum State { DISCONNECTED, CONNECTED }

const DEFAULT_IP          := "192.168.1.1"
const DEFAULT_PORT        := "65432"
const KEYBOARD_PADDING    := 16.0
const TOP_PADDING         := 12.0
const SIDE_PADDING        := 16.0
const FOCUS_MARGIN        := 24.0
const PANEL_MAX_WIDTH     := 690.0
const KEYBOARD_LERP_SPEED := 18.0
const SETTINGS_ICON       := preload("res://assets/settings_icon.svg")
const CLOSE_ICON          := preload("res://assets/close_icon.svg")

var _state: State = State.DISCONNECTED
var _client: Node = null
var _current_offset_top    := 0.0
var _current_offset_bottom := 0.0
var _last_kb_overlap       := 0.0
var _last_focused: Control = null
var _pending_focus_scroll  := false

@onready var overlay:         ColorRect       = $Overlay
@onready var keyboard_scroll: ScrollContainer = $Overlay/KeyboardScroll
@onready var center_box:      CenterContainer = $Overlay/KeyboardScroll/CenterBox
@onready var panel:           PanelContainer  = $Overlay/KeyboardScroll/CenterBox/Panel
@onready var ip_field:        LineEdit        = $Overlay/KeyboardScroll/CenterBox/Panel/VBox/IPRow/IPField
@onready var port_field:      LineEdit        = $Overlay/KeyboardScroll/CenterBox/Panel/VBox/PortRow/PortField
@onready var action_btn:      Button          = $Overlay/KeyboardScroll/CenterBox/Panel/VBox/ActionBtn
@onready var status_label:    Label           = $Overlay/KeyboardScroll/CenterBox/Panel/VBox/StatusLabel
@onready var toggle_btn:      Button          = $ToggleBtn
@onready var host_label:      Label           = $HostLabel


func _ready() -> void:
	_client = get_parent().get_node_or_null("Client")
	if _client == null:
		push_error("ConnectHUD: could not find sibling node 'Client'.")

	var default_ip := _get_default_ip()
	ip_field.text             = default_ip
	ip_field.placeholder_text = default_ip
	port_field.text           = DEFAULT_PORT
	status_label.text         = ""

	action_btn.pressed.connect(_on_action_pressed)
	toggle_btn.pressed.connect(_on_toggle_pressed)
	ip_field.text_submitted.connect(_on_ip_submitted)
	port_field.text_submitted.connect(_on_port_submitted)
	overlay.resized.connect(_update_panel_width)
	_update_panel_width()

	_apply_state()
	_set_host_label("", 0)    # initialise pill to "Not connected"
	_set_overlay_visible(true)


func _process(delta: float) -> void:
	if not overlay.visible:
		return
	_update_panel_for_keyboard(delta)


func _input(event: InputEvent) -> void:
	if not overlay.visible:
		return
	var press_pos := Vector2.ZERO
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not (mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT):
			return
		press_pos = mb.position
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if not touch.pressed:
			return
		press_pos = touch.position
	else:
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null or not panel.is_ancestor_of(focused):
		return
	var local_pos: Vector2 = transform.affine_inverse() * press_pos
	if not panel.get_global_rect().has_point(local_pos):
		_release_input_focus()


# ── Toggle ────────────────────────────────────────────────────────────────────

func _on_toggle_pressed() -> void:
	_set_overlay_visible(not overlay.visible)


func _on_ip_submitted(_text: String) -> void:
	if port_field.editable:
		port_field.grab_focus()
	else:
		_release_input_focus()


func _on_port_submitted(_text: String) -> void:
	_release_input_focus()


# ── Connect / Disconnect ──────────────────────────────────────────────────────

func _on_action_pressed() -> void:
	if _state == State.CONNECTED:
		_do_disconnect()
		return

	var host := ip_field.text.strip_edges()
	if host.is_empty():
		_show_error("IP address cannot be empty.")
		return
	var parts := host.split(".")
	if parts.size() != 4:
		_show_error("Invalid IP address.")
		return
	for part in parts:
		if not part.is_valid_int():
			_show_error("Invalid IP address.")
			return
		var v := int(part)
		if v < 0 or v > 255:
			_show_error("IP octet out of range (0-255).")
			return

	var port_str := port_field.text.strip_edges()
	if not port_str.is_valid_int():
		_show_error("Port must be a number.")
		return
	var port := int(port_str)
	if port < 1 or port > 65535:
		_show_error("Port must be between 1 and 65535.")
		return

	_show_info("Connecting...")
	if _client != null and _client.connect_to(host, port):
		_state = State.CONNECTED
		_show_success("Connected  %s : %d" % [host, port])
		_set_host_label(host, port)
		_apply_state()
		_set_overlay_visible(false)
	else:
		_show_error("Failed to set destination. Check IP / port.")


func _do_disconnect() -> void:
	if _client != null:
		_client.disconnect_from()
	_state = State.DISCONNECTED
	status_label.text = ""
	_set_host_label("", 0)
	_apply_state()
	_set_overlay_visible(true)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _set_overlay_visible(vis: bool) -> void:
	overlay.visible = vis
	toggle_btn.icon = CLOSE_ICON if vis else SETTINGS_ICON
	toggle_btn.text = ""
	if not vis:
		_release_input_focus()
		_current_offset_top = 0.0
		_current_offset_bottom = 0.0
		_last_kb_overlap = 0.0
		_last_focused = null
		_pending_focus_scroll = false
		_apply_scroll_offsets(0.0, 0.0)
		keyboard_scroll.scroll_vertical = 0
		host_label.visible = true
		toggle_btn.visible = true


func _update_panel_width() -> void:
	if overlay.size.x <= 0.0:
		return
	panel.custom_minimum_size.x = clampf(overlay.size.x - SIDE_PADDING * 2.0, 280.0, PANEL_MAX_WIDTH)


# ── Virtual keyboard avoidance ────────────────────────────────────────────────

func _release_input_focus() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and panel.is_ancestor_of(focused):
		focused.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()


func _update_panel_for_keyboard(delta: float) -> void:
	var kb_overlap := _get_keyboard_overlap()
	var targets := _compute_target_offsets(kb_overlap)
	var target_top := targets.x
	var target_bottom := targets.y

	var lerp_weight := 1.0 - exp(-KEYBOARD_LERP_SPEED * delta)
	var prev_top := _current_offset_top
	var prev_bottom := _current_offset_bottom

	if absf(target_top - _current_offset_top) < 0.5:
		_current_offset_top = target_top
	else:
		_current_offset_top = lerpf(_current_offset_top, target_top, lerp_weight)

	if absf(target_bottom - _current_offset_bottom) < 0.5:
		_current_offset_bottom = target_bottom
	else:
		_current_offset_bottom = lerpf(_current_offset_bottom, target_bottom, lerp_weight)

	_apply_scroll_offsets(_current_offset_top, _current_offset_bottom)

	var layout_moving := (
		absf(_current_offset_top - prev_top) > 0.5
		or absf(_current_offset_bottom - prev_bottom) > 0.5
		or absf(kb_overlap - _last_kb_overlap) > 0.5
	)
	_last_kb_overlap = kb_overlap

	var host_bottom := host_label.position.y + host_label.size.y
	host_label.visible = (
		(kb_overlap <= 0.0 and is_zero_approx(_current_offset_top))
		or panel.global_position.y >= host_bottom
	)
	toggle_btn.visible = kb_overlap <= 0.0

	if kb_overlap <= 0.0 and is_zero_approx(_current_offset_top) and is_zero_approx(_current_offset_bottom):
		if keyboard_scroll.scroll_vertical != 0:
			keyboard_scroll.scroll_vertical = 0
		_pending_focus_scroll = false
		_last_focused = get_viewport().gui_get_focus_owner()
		return

	var focused := get_viewport().gui_get_focus_owner()
	if focused != _last_focused:
		_last_focused = focused
		_pending_focus_scroll = focused != null and panel.is_ancestor_of(focused)

	if focused != null and panel.is_ancestor_of(focused) and (layout_moving or _pending_focus_scroll):
		_ensure_focused_control_visible(focused)
		if not layout_moving:
			_pending_focus_scroll = false


func _apply_scroll_offsets(offset_top_val: float, offset_bottom_val: float) -> void:
	keyboard_scroll.offset_top    = offset_top_val
	keyboard_scroll.offset_bottom = offset_bottom_val


func _get_keyboard_overlap() -> float:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	var kb_height_px := DisplayServer.virtual_keyboard_get_height()
	if kb_height_px <= 0:
		return 0.0
	var screen_xform := get_viewport().get_screen_transform()
	var scale_y := screen_xform.get_scale().y
	if is_zero_approx(scale_y):
		return float(kb_height_px)
	var kb_top_window := float(DisplayServer.window_get_size().y - kb_height_px)
	var kb_top_viewport := (kb_top_window - screen_xform.origin.y) / scale_y
	var overlay_bottom := overlay.global_position.y + overlay.size.y
	return maxf(0.0, overlay_bottom - kb_top_viewport)


func _compute_target_offsets(kb_overlap: float) -> Vector2:
	if kb_overlap <= 0.0:
		return Vector2.ZERO

	var overlay_h := overlay.size.y
	var panel_h := maxf(panel.size.y, panel.get_combined_minimum_size().y)
	var bottom_limit := maxf(TOP_PADDING, overlay_h - kb_overlap - KEYBOARD_PADDING)
	var host_bottom_limit := maxf(TOP_PADDING, host_label.position.y + host_label.size.y + KEYBOARD_PADDING)

	var target_top := host_bottom_limit if panel_h <= bottom_limit - host_bottom_limit else TOP_PADDING
	var target_bottom := minf(0.0, -(overlay_h - bottom_limit))
	return Vector2(target_top, target_bottom)


func _ensure_focused_control_visible(focused: Control) -> void:
	var viewport_h := maxf(0.0, overlay.size.y + _current_offset_bottom - _current_offset_top)
	if viewport_h <= 0.0:
		return
	var content_top_y := center_box.global_position.y
	var target_top := focused.global_position.y - content_top_y - FOCUS_MARGIN
	var target_bottom := focused.global_position.y - content_top_y + focused.size.y + FOCUS_MARGIN

	var current_scroll := float(keyboard_scroll.scroll_vertical)
	var visible_bottom := current_scroll + viewport_h

	var desired_scroll := current_scroll
	if target_bottom > visible_bottom:
		desired_scroll = target_bottom - viewport_h
	if target_top < desired_scroll:
		desired_scroll = target_top

	var panel_h := maxf(panel.size.y, panel.get_combined_minimum_size().y)
	var content_h := maxf(center_box.size.y, panel_h)
	var max_scroll := maxf(0.0, content_h - viewport_h)
	keyboard_scroll.scroll_vertical = int(roundf(clampf(desired_scroll, 0.0, max_scroll)))


func _get_default_ip() -> String:
	return _pick_local_ipv4(IP.get_local_addresses())


func _pick_local_ipv4(addresses: PackedStringArray) -> String:
	var best_ip := ""
	var best_priority := 999
	for raw in addresses:
		var addr := raw.strip_edges()
		var parts := addr.split(".")
		if parts.size() != 4:
			continue
		var valid := true
		var octets := PackedInt32Array()
		for part in parts:
			if not part.is_valid_int():
				valid = false
				break
			var octet := int(part)
			if octet < 0 or octet > 255:
				valid = false
				break
			octets.append(octet)
		if not valid:
			continue
		var o0 := octets[0]
		var o1 := octets[1]
		if o0 == 0 or o0 == 127 or (o0 == 169 and o1 == 254):
			continue
		var priority := 4
		if o0 == 192 and o1 == 168:
			priority = 1
		elif o0 == 10:
			priority = 2
		elif o0 == 172 and o1 >= 16 and o1 <= 31:
			priority = 3
		if priority < best_priority:
			best_priority = priority
			best_ip = addr
			if priority == 1:
				return best_ip
	return best_ip if not best_ip.is_empty() else DEFAULT_IP


func _apply_state() -> void:
	match _state:
		State.DISCONNECTED:
			action_btn.text     = "CONNECT"
			ip_field.editable   = true
			port_field.editable = true
		State.CONNECTED:
			action_btn.text     = "DISCONNECT"
			ip_field.editable   = false
			port_field.editable = false


func _set_host_label(h: String, p: int) -> void:
	if h.is_empty():
		host_label.text = "Not connected"
		host_label.add_theme_color_override("font_color", Color(0.45, 0.52, 0.68, 1.0))
	else:
		host_label.text = "%s : %d" % [h, p]
		host_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.6, 1.0))


func _show_error(msg: String) -> void:
	status_label.text = msg
	status_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.38))


func _show_success(msg: String) -> void:
	status_label.text = msg
	status_label.add_theme_color_override("font_color", Color(0.38, 1.0, 0.55))


func _show_info(msg: String) -> void:
	status_label.text = msg
	status_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
