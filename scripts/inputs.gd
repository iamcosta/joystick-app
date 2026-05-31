extends Node2D

signal sendInput(event)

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


func _input(event):
	sendInput.emit(event)
