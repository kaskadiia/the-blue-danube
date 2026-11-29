extends Node

@onready var start : Button = $MainMenu/Button #TEMPORARY, DO A MAIN MENU MANAGER LATER
@onready var MainMenu : Control = $MainMenu
@onready var SceneTransitionAnim : AnimationPlayer = $TransitionLayer/Transition/AnimationPlayer

@export var rhythmGameNode : Node2D

func _ready() -> void:
	# Rhythm Play
	start.pressed.connect(func():
		MainMenu.process_mode = Node.PROCESS_MODE_DISABLED
		sceneTransition(preload("uid://bplt7nhtf4opx"), ["toggleMainMenu"]))

func _process(_delta: float) -> void:
	pass

func sceneTransition(scene, extraAction : Array, data : Dictionary = {}):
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
