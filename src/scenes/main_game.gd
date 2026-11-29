extends Node

@onready var start : Button = $MainMenu/Button #TEMPORARY, DO A MAIN MENU MANAGER LATER
@onready var MainMenu : Control = $MainMenu
@onready var SceneTransitionAnim : AnimationPlayer = $Transition/AnimationPlayer

@export var rhythmGameScene : PackedScene = preload("uid://bplt7nhtf4opx")

func _ready() -> void:
	start.pressed.connect(sceneTransition.bind(rhythmGameScene, "toggleMainMenu"))

func _process(delta: float) -> void:
	pass

func sceneTransition(scene : PackedScene, extraAction : String = ""):
	SceneTransitionAnim.play("curtains-close")
	await SceneTransitionAnim.animation_finished

	# Extra Actions
	match extraAction:
		"toggleMainMenu":
			if MainMenu.visible == true:
				MainMenu.hide()
			else:
				MainMenu.show()

	await get_tree().create_timer(0.5).timeout
	var newScene = scene.instantiate()
	add_child(newScene)
	MainMenu.hide()

	SceneTransitionAnim.play_backwards("curtains-close")
	return newScene
