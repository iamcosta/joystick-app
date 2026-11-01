extends CanvasLayer

enum State { DISCONNECTED, CONNECTED }

const DEFAULT_IP   := "192.168.1.1"
const DEFAULT_PORT := "65432"

var _state: State = State.DISCONNECTED
var _client: Node = null

@onready var overlay:      ColorRect = $Overlay
@onready var ip_field:     LineEdit  = $Overlay/Panel/VBox/IPRow/IPField
@onready var port_field:   LineEdit  = $Overlay/Panel/VBox/PortRow/PortField
@onready var action_btn:   Button    = $Overlay/Panel/VBox/ActionBtn
@onready var status_label: Label     = $Overlay/Panel/VBox/StatusLabel
@onready var toggle_btn:   Button    = $ToggleBtn
@onready var host_label:   Label     = $HostLabel


func _ready() -> void:
	_client = get_parent().get_node_or_null("Client")
	if _client == null:
		push_error("ConnectHUD: could not find sibling node 'Client'.")

	ip_field.text     = DEFAULT_IP
	port_field.text   = DEFAULT_PORT
	status_label.text = ""

	action_btn.pressed.connect(_on_action_pressed)
	toggle_btn.pressed.connect(_on_toggle_pressed)

	_apply_state()
	_set_host_label("", 0)    # initialise pill to "Not connected"
	_set_overlay_visible(true)


# ── Toggle ────────────────────────────────────────────────────────────────────

func _on_toggle_pressed() -> void:
	_set_overlay_visible(not overlay.visible)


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
	toggle_btn.text = "X" if vis else "o"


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
