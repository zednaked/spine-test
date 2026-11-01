extends SpineSprite

@onready var value_label: Label = $Attach/ValueLabel

func _ready() -> void:
	value_label.modulate.a = 0.0
	get_animation_state().set_animation("2.idle", true, 0)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return

	match event.keycode:
		KEY_1:
			var state = get_animation_state()
			var start_entry = state.set_animation("1.start", false, 0)
			var idle = state.add_animation("2.idle", false, 0, 0.0)
			idle.set_time_scale(0.5)
			state.add_animation("3.end", false, 0, 0.0)

			var tween = create_tween()
			tween.tween_property(value_label, "modulate:a", 1.0, start_entry.get_animation().get_duration())
