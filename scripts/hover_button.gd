extends Button

## 悬停时放大倍率
@export var hover_scale: float = 1.08
## 悬停时高亮颜色（模色相乘）
@export var hover_modulate: Color = Color(1.15, 1.15, 1.15, 1.0)
## 动画时长（秒）
@export var tween_time: float = 0.12


func _ready() -> void:
	mouse_entered.connect(_animate_to.bind(hover_scale, hover_modulate))
	mouse_exited.connect(_animate_to.bind(1.0, Color.WHITE))


func _animate_to(target_scale: float, target_modulate: Color) -> void:
	# 围绕按钮中心缩放
	pivot_offset = size * 0.5
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE * target_scale, tween_time)
	tween.parallel().tween_property(self, "modulate", target_modulate, tween_time)
