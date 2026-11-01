extends Node

var socket     := PacketPeerUDP.new()
var host       := ""
var port       := 0
var _connected := false


# ─── Called by the connect HUD ────────────────────────────────────────────────

func connect_to(new_host: String, new_port: int) -> bool:
	# Always start fresh
	socket.close()
	socket = PacketPeerUDP.new()
	_connected = false

	# Bind to any available local port so the OS assigns a source port.
	# Without this, put_packet() silently drops the packet on most platforms.
	var bind_err = socket.bind(0)   # 0 = let the OS pick a free port
	if bind_err != OK:
		push_error("UDP: bind failed (err %d)" % bind_err)
		return false

	# Set the remote destination
	var dest_err = socket.set_dest_address(new_host, new_port)
	if dest_err != OK:
		push_error("UDP: set_dest_address %s:%d failed (err %d)" % [new_host, new_port, dest_err])
		socket.close()
		return false

	host       = new_host
	port       = new_port
	_connected = true
	print("UDP: bound locally, sending to %s:%d" % [host, port])
	return true


func disconnect_from() -> void:
	socket.close()
	socket     = PacketPeerUDP.new()
	_connected = false
	host       = ""
	port       = 0
	print("UDP: disconnected")


func is_connected_to_host() -> bool:
	return _connected


# ─── Send ─────────────────────────────────────────────────────────────────────

func send_packet(message: String) -> void:
	if not _connected:
		return
	socket.put_packet(message.to_utf8_buffer())


# ─── Signal handler wired from JoystickHUD ────────────────────────────────────

func _on_joystick_hud_send_input(event: String) -> void:
	send_packet(event)
