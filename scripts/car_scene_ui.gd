extends Node3D

## 点返回按钮后切回的场景
@export_file("*.tscn") var menu_scene: String = "res://scenes/start_menu.tscn"

## 截屏保存目录
@export var screenshot_dir: String = "res://picture"

@onready var _ui: CanvasLayer = $UI
@onready var _back_button: Button = $UI/BackButton
@onready var _switch_button: Button = $UI/SwitchCarButton
@onready var _shot_button: Button = $UI/ShotButton
@onready var _auto_rotate_button: CheckButton = $UI/AutoRotateButton
@onready var _toast: Label = $UI/Toast
@onready var _color_bar: HBoxContainer = $UI/ColorBar
@onready var _camera: OrbitCamera = $OrbitCamera

## 可切换的车型（与各自的地面倒影一一对应）
@onready var _cars: Array[Node3D] = [$Car, $CarB]
@onready var _reflections: Array[Node3D] = [$CarReflection, $CarBReflection]

## 各颜色按钮对应的车身颜色，顺序与 ColorBar 子节点一致
const CAR_COLORS: Array[Color] = [
	Color("#d94f4f"),
	Color("#4a90d9"),
	Color("#4fbf6a"),
	Color("#e8c33d"),
	Color("#8e5fd6"),
]

var _car_index: int = 0
var _toast_tween: Tween


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)
	_switch_button.pressed.connect(_switch_car)
	_shot_button.pressed.connect(_capture_screenshot)
	_auto_rotate_button.toggled.connect(_on_auto_rotate_toggled)

	var buttons := _color_bar.get_children()
	for i in mini(buttons.size(), CAR_COLORS.size()):
		var button := buttons[i] as Button
		if button != null:
			button.pressed.connect(_set_body_color.bind(CAR_COLORS[i], i))

	_apply_car_visibility()
	_highlight_color_button(0)

	# 进入场景默认不自动旋转
	_auto_rotate_button.button_pressed = false
	_camera.auto_orbit_enabled = false


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(menu_scene)


func _switch_car() -> void:
	_car_index = (_car_index + 1) % _cars.size()
	_apply_car_visibility()


## 只显示当前选中车型及其倒影
func _apply_car_visibility() -> void:
	for i in _cars.size():
		var active := i == _car_index
		_cars[i].visible = active
		_reflections[i].visible = active
	_switch_button.text = "切换车辆 %d/%d" % [_car_index + 1, _cars.size()]


## 自动旋转开关
func _on_auto_rotate_toggled(toggled_on: bool) -> void:
	_camera.auto_orbit_enabled = toggled_on


## 车漆与倒影同步换色（对所有车型生效）
func _set_body_color(color: Color, index: int) -> void:
	for car in _cars:
		var body := car.get_node_or_null("Body") as MeshInstance3D
		if body != null:
			var body_material := body.material_override as StandardMaterial3D
			if body_material != null:
				body_material.albedo_color = color

	for reflection in _reflections:
		var body := reflection.get_node_or_null("Body") as MeshInstance3D
		if body != null:
			var reflection_material := body.material_override as ShaderMaterial
			if reflection_material != null:
				reflection_material.set_shader_parameter("tint", color)

	_highlight_color_button(index)


## 当前选中的颜色按钮高亮（其余变暗）
func _highlight_color_button(active: int) -> void:
	var buttons := _color_bar.get_children()
	for i in buttons.size():
		if buttons[i] is Button:
			buttons[i].self_modulate = Color(1, 1, 1, 1) if i == active else Color(0.55, 0.55, 0.55, 1)


## 截屏当前画面（隐藏 UI）并以时间命名保存到 picture 文件夹
func _capture_screenshot() -> void:
	_ui.visible = false
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_ui.visible = true

	if DirAccess.make_dir_recursive_absolute(screenshot_dir) != OK:
		push_error("无法创建截图目录：%s" % screenshot_dir)
		_show_toast("截图失败：无法创建目录")
		return

	var timestamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "%s/%s.png" % [screenshot_dir, timestamp]
	var err := image.save_png(path)
	if err != OK:
		push_error("保存截图失败：%s（错误码 %d）" % [path, err])
		_show_toast("截图失败（错误码 %d）" % err)
		return

	_show_toast("截图已保存：%s.png" % timestamp)


## 顶部浮出提示，1.2 秒后淡出
func _show_toast(message: String) -> void:
	_toast.text = message
	_toast.visible = true
	_toast.modulate.a = 1.0

	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(_hide_toast)


func _hide_toast() -> void:
	_toast.visible = false
