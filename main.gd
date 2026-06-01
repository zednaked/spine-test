extends SpineSprite

var current_entry: SpineTrackEntry

func _ready() -> void:
	current_entry = get_animation_state().set_animation("walk", true, 0)
	current_entry.set_time_scale(0.3)

	_attach_label_to_bone("head", "HEAD")
	_attach_label_to_bone("gun-tip", "GUN TIP")

func _attach_label_to_bone(bone_name: String, text: String) -> void:
	var bone_node = SpineBoneNode.new()
	bone_node.bone_name = bone_name
	bone_node.set_bone_mode(SpineConstant.BoneMode_Follow)
	add_child(bone_node)

	var label = Label.new()
	label.text = text
	# Compensar a escala do SpineSprite (0.35, 0.35) para o texto ficar legível
	label.scale = Vector2(1.0 / 0.35, 1.0 / 0.35)
	label.position = Vector2(-20, -20)
	bone_node.add_child(label)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return

	var state = get_animation_state()

	match event.keycode:
		KEY_1:
			current_entry.set_time_scale(1.0)
			print("normal")
		KEY_2:
			current_entry.set_time_scale(0.2)
			print("lento")
		KEY_3:
			current_entry.set_time_scale(0.0)
			print("pausado")
		KEY_4:
			current_entry.set_time_scale(3.0)
			print("rapido")
		KEY_5:
			current_entry = state.set_animation("run", true, 0)
		KEY_6:
			current_entry = state.set_animation("walk", true, 0)
		KEY_7:
			current_entry = state.set_animation("jump", false, 0)
