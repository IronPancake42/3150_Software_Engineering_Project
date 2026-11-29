# Sources: https://github.com/kobeDevStuff/Godot-UI-Tutorial/blob/main/scripts/animated_button.gd, https://www.youtube.com/watch?v=cIetsUMtyQc
extends Node
class_name AnimatedButtonModule

@export var ease_type: Tween.EaseType
@export var transition_type: Tween.TransitionType
@export var animation_duration := 0.07
@export var scale_amount: Vector2 = Vector2(1.1, 1.1)
@export var squash_scale_amount: Vector2 = Vector2(1.2, 0.9)

@onready var button: Button = get_parent()

var tween: Tween

func _ready() -> void:
	button.offset_transform_enabled = true
	button.mouse_entered.connect(_on_anim_button_mouse_hovered.bind(true))
	button.mouse_exited.connect(_on_anim_button_mouse_hovered.bind(false))
	button.button_down.connect(_on_anim_button_button_down)

func reset_tween() -> Tween:
	if tween and tween.is_valid():
		tween.kill() # drop old anim so tweens dont fight
	tween = create_tween().set_ease(ease_type).set_trans(transition_type)
	return tween

func _on_anim_button_mouse_hovered(hovered: bool) -> void:
	reset_tween().tween_property(button, ^"offset_transform_scale", 
		scale_amount if hovered else Vector2.ONE, animation_duration)

func _on_anim_button_button_down() -> void:
	reset_tween()
	tween.tween_property(button, ^"offset_transform_scale", squash_scale_amount, animation_duration / 2).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(button, ^"offset_transform_scale", scale_amount, animation_duration).set_trans(Tween.TRANS_ELASTIC)
	
	SoundPlayer.play()
