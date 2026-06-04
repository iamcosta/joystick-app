extends Node2D

signal sendInput(event: String)

@export var axisSBRange: float = 10

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	# Action
	pressButton(JOY_BUTTON_A, "A", $Action/A)
	pressButton(JOY_BUTTON_B, "B", $Action/B)
	pressButton(JOY_BUTTON_X, "X", $Action/X)
	pressButton(JOY_BUTTON_Y, "Y", $Action/Y)
	# Special
	pressButton(JOY_BUTTON_START, "Menu", $Special/Menu)
	pressButton(JOY_BUTTON_BACK, "View", $Special/View)
	# SB Stickers
	pressButton(JOY_BUTTON_LEFT_STICK, "L", $LSB/Pointer)
	pressButton(JOY_BUTTON_RIGHT_STICK, "R", $RSB/Pointer)
	# Shoulders
	pressButton(JOY_BUTTON_LEFT_SHOULDER, "LB", $Shoulders/Left/LB)
	pressButton(JOY_BUTTON_RIGHT_SHOULDER, "RB", $Shoulders/Right/RB)
	pressTriggerAxis(JOY_AXIS_TRIGGER_RIGHT, $Shoulders/Left/LT, $Shoulders/Left/LTHover)
	pressTriggerAxis(JOY_AXIS_TRIGGER_LEFT, $Shoulders/Right/RT, $Shoulders/Right/RTHover)
	# SB Analog
	pressSBAxis(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, $LSB/Pointer, $LSB/Border)
	pressSBAxis(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, $RSB/Pointer, $RSB/Border)
	# DPad
	pressDPad(JOY_BUTTON_DPAD_DOWN, $Dpad/Down)
	pressDPad(JOY_BUTTON_DPAD_RIGHT, $Dpad/Right)
	pressDPad(JOY_BUTTON_DPAD_UP, $Dpad/Up)
	pressDPad(JOY_BUTTON_DPAD_LEFT, $Dpad/Left)
	
	# A
	if Input.is_joy_button_pressed(0, JOY_BUTTON_A):
		sendInput.emit("BTN:304:1")
	else:
		sendInput.emit("BTN:304:0")
	# B
	if Input.is_joy_button_pressed(0, JOY_BUTTON_B):
		sendInput.emit("BTN:305:1")
	else:
		sendInput.emit("BTN:305:0")
	# X
	if Input.is_joy_button_pressed(0, JOY_BUTTON_X):
		sendInput.emit("BTN:307:1")
	else:
		sendInput.emit("BTN:307:0")
	# Y
	if Input.is_joy_button_pressed(0, JOY_BUTTON_Y):
		sendInput.emit("BTN:308:1")
	else:
		sendInput.emit("BTN:308:0")
	
	# START
	if Input.is_joy_button_pressed(0, JOY_BUTTON_START):
		sendInput.emit("BTN:315:1")
	else:
		sendInput.emit("BTN:315:0")
	# BACK
	if Input.is_joy_button_pressed(0, JOY_BUTTON_BACK):
		sendInput.emit("BTN:314:1")
	else:
		sendInput.emit("BTN:314:0")
	
	# L/L3
	if Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK):
		sendInput.emit("BTN:317:1")
	else:
		sendInput.emit("BTN:317:0")
	# R/R3
	if Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_STICK):
		sendInput.emit("BTN:318:1")
	else:
		sendInput.emit("BTN:318:0")
	
	# LB/L1
	if Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER):
		sendInput.emit("BTN:310:1")
	else:
		sendInput.emit("BTN:310:0")
	# RB/R1
	if Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER):
		sendInput.emit("BTN:311:1")
	else:
		sendInput.emit("BTN:311:0")
	
	# DPAD UP
	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP):
		sendInput.emit("AXIS:17:-1")
	# DPAD DOWN
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN):
		sendInput.emit("AXIS:17:1")
	else:
		sendInput.emit("AXIS:17:0")
	# DPAD LEFT
	if Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT):
		sendInput.emit("AXIS:16:-1")
	# DPAD RIGHT
	elif Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT):
		sendInput.emit("AXIS:16:1")
	else:
		sendInput.emit("AXIS:16:0")
	
	# LT/L2
	var lt = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT);
	sendInput.emit("AXIS:2:%s" % str(lt * 1023))
	# RT/R2
	var rt = Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
	sendInput.emit("AXIS:5:%s" % str(rt * 1023))

	# ANALOG LEFT HORIZONTAL
	var xl = Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	sendInput.emit("AXIS:0:%s" % str(xl * 32767))
	# ANALOG LEFT VERTICAL
	var yl = Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	sendInput.emit("AXIS:1:%s" % str(yl * 32767))
	
	# ANALOG RIGHT VERTICAL
	var xr = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	sendInput.emit("AXIS:3:%s" % str(xr * 32767))
	# ANALOG RIGHT HORIZONTAL
	var yr = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	sendInput.emit("AXIS:4:%s" % str(yr * 32767))
	
	pass

func pressButton(button: int, asset: String, object: Sprite2D) -> void:
	var assetPathIdle: String = "res://assets/%s_idle.png" % asset
	var assetPathPressed: String = "res://assets/%s_pressed.png" % asset 
	var pressed: bool = Input.is_joy_button_pressed(0, button)
	if pressed:
		object.texture = load(assetPathPressed)
	else:
		object.texture = load(assetPathIdle)

func pressSBAxis(buttonX: int, buttonY: int, pointer: Sprite2D, area: Sprite2D) -> void:
	var horizontal = Input.get_joy_axis(0, buttonX)
	var vertical = Input.get_joy_axis(0, buttonY)
	if horizontal != 0 or vertical != 0:
		pointer.position = Vector2(area.position.x + (horizontal * axisSBRange), area.position.y + (vertical * axisSBRange))
	else:
		pointer.position = area.position

func pressTriggerAxis(button: int, normalSprite: Sprite2D, hoverSprite: Sprite2D) -> void:
	var axisForce: float = Input.get_joy_axis(0, button);
	normalSprite.visible = axisForce < 0.1
	hoverSprite.self_modulate.a = axisForce

func pressDPad(button: int, sprite: Sprite2D) -> void:
	var pressed: bool = Input.is_joy_button_pressed(0, button)
	sprite.visible = pressed


#func _input(event):
	#sendInput.emit(event)
