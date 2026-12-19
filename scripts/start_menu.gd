extends Control

## 点击开始按钮后切换到的场景
@export_file("*.tscn") var next_scene: String = "res://scenes/car_demo.tscn"

@onready var _start_button: Button = $Layout/StartButton


func _ready() -> void:
	_start_button.pressed.connect(_on_start_button_pressed)


func _on_start_button_pressed() -> void:
	get_tree().change_scene_to_file(next_scene)
