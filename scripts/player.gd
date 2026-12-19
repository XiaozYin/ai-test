extends CharacterBody2D

## 水平移动速度（像素/秒）
@export var speed: float = 300.0


func _physics_process(_delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	velocity.x = direction * speed
	move_and_slide()
