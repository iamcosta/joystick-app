extends Node

var socket := PacketPeerUDP.new()
var host := "192.168.100.8"
var port := 65432

func _ready() -> void:
	# Set target destination for UDP packets
	var error = socket.set_dest_address(host, port)
	if error != OK:
		print("Failed to set UDP destination.")

func _process(delta: float) -> void:
	pass

func send_packet(message: String) -> void:
	# Convert string to byte payload and dispatch
	var packet: PackedByteArray = message.to_utf8_buffer()
	socket.put_packet(packet)
	print("Sent UDP Packet: ", message)


func _on_joystick_hud_send_input(event: Variant) -> void:
	send_packet(event.as_text())
