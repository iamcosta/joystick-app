extends Node

# The URL we will connect to.
# Use "ws://localhost:9080" if testing with the minimal server example below.
# `wss://` is used for secure connections,
# while `ws://` is used for plain text (insecure) connections.
@export var websocket_url = "ws://localhost:9080"

# Our WebSocketClient instance.
var socket = WebSocketPeer.new()


func _ready():
	# Initiate connection to the given URL.
	var err = socket.connect_to_url(websocket_url)
	if err == OK:
		print("Connecting to %s..." % websocket_url)
		# Wait for the socket to connect.
		await get_tree().create_timer(2).timeout

		# Send data.
		print("> Sending test packet.")
		socket.send_text("Test packet")
	else:
		push_error("Unable to connect.")
		set_process(false)


func _process(_delta):
	socket.poll()
	socket.set_no_delay(true)

func _on_joystick_hud_send_input(event: Variant) -> void:
	var socketState = socket.get_ready_state()
	if socketState == WebSocketPeer.STATE_OPEN:
		socket.send_text(event.as_text())
