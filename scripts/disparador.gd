class_name Disparador
extends Area3D

signal evento(posicion: Vector3)

@export var que_representa: String = "curacion_plutonio"

func _enter_tree() -> void:
	add_to_group("disparadores")

func _ready() -> void:
	collision_layer = 4
	collision_mask = 8
	body_entered.connect(func(_b: Node3D) -> void:
		evento.emit(global_position)
	)
