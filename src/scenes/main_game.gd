extends Node

@onready var MainMenu : Control = $MainMenu
@onready var Buttons : Control = $MainMenu/Buttons
@onready var SceneTransitionAnim : AnimationPlayer = $TransitionLayer/Transition/AnimationPlayer
@onready var MusicPlayer : AudioStreamPlayer = $MusicPlayer
@onready var SoundEffectPlayer : AudioStreamPlayer = $SoundEffectPlayer

@export var rhythmGameNode : Node2D

func _ready() -> void:
	for button : Button in Buttons.get_children():
		match button.name:
			"RhythmPlay":
				button.pressed.connect(func():
					print('hi')
					MainMenu.process_mode = Node.PROCESS_MODE_DISABLED
					sceneTransition(preload("uid://bplt7nhtf4opx"), ["toggleMainMenu"]))
			"Story":
				pass
			"Settings":
				button.pressed.connect(func():
					pass)

func _process(_delta: float) -> void:
	pass

func sceneTransition(scene, extraAction : Array, data : Dictionary = {}):
	print("ji")
	SceneTransitionAnim.play("curtains-close")
	await SceneTransitionAnim.animation_finished

	# Extra Actions
	if extraAction.has("toggleMainMenu"):
		if MainMenu.visible == true:
			MainMenu.hide()
		else:
			MainMenu.process_mode = Node.PROCESS_MODE_INHERIT
			MainMenu.show()
	if extraAction.has("freeSelf"):
		if data.has("selfNode"):
			data["selfNode"].queue_free()

	await get_tree().create_timer(0.5).timeout
	if scene is PackedScene:
		var newScene = scene.instantiate()
		add_child(newScene)

		# Signals
		if newScene.has_signal("game_concluded"):
			newScene.game_concluded.connect(sceneTransition)

	SceneTransitionAnim.play_backwards("curtains-close")
