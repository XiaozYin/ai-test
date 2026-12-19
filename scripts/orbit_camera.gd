extends Camera3D
class_name OrbitCamera

## 环绕目标（车辆）
@export var target: Node3D
## 相机到注视点的距离（滚轮缩放会修改它）
@export var distance: float = 7.0
## 初始俯仰角（度，正值表示从上方看）
@export var elevation_degrees: float = 13.0
## 注视点相对目标原点的高度
@export var look_height: float = 0.9
## 是否自动环绕（默认关闭，由界面开关控制）
@export var auto_orbit_enabled: bool = false
## 自动环绕速度（弧度/秒）
@export var auto_orbit_speed: float = 0.6
## 键盘手动环绕速度（弧度/秒）
@export var manual_orbit_speed: float = 1.5

@export_group("鼠标操作")
## 拖拽灵敏度（弧度/像素）
@export var drag_sensitivity: float = 0.005
## 滚轮每一格缩放的距离（米）
@export var zoom_step: float = 0.8
## 距离上下限（米）
@export var min_distance: float = 3.0
@export var max_distance: float = 20.0
## 俯仰角上下限（度）
@export var min_elevation_degrees: float = -10.0
@export var max_elevation_degrees: float = 80.0

var _angle: float = 0.0
var _elevation: float = 0.0
var _dragging: bool = false


func _ready() -> void:
	_elevation = deg_to_rad(elevation_degrees)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				_dragging = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					distance = clampf(distance - zoom_step, min_distance, max_distance)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					distance = clampf(distance + zoom_step, min_distance, max_distance)
	elif event is InputEventMouseMotion and _dragging:
		_angle -= event.relative.x * drag_sensitivity
		_elevation = clampf(_elevation + event.relative.y * drag_sensitivity,
				deg_to_rad(min_elevation_degrees), deg_to_rad(max_elevation_degrees))


func _process(delta: float) -> void:
	if target == null:
		return
	# 只有开关打开时才自动环绕
	if auto_orbit_enabled and not _dragging:
		_angle += auto_orbit_speed * delta
	_angle += Input.get_axis("move_left", "move_right") * manual_orbit_speed * delta

	var center := target.global_position + Vector3(0.0, look_height, 0.0)
	var horizontal := cos(_elevation) * distance
	global_position = center + Vector3(sin(_angle) * horizontal, sin(_elevation) * distance, cos(_angle) * horizontal)
	look_at(center, Vector3.UP)
