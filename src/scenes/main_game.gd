extends Node

@onready var MainMenu : Control = $MainMenu
@onready var Buttons : Control = $MainMenu/Buttons
@onready var Menus : Control = $MainMenu/Menus
@onready var SceneTransitionAnim : AnimationPlayer = $TransitionLayer/Transition/AnimationPlayer
@onready var MusicPlayer : AudioStreamPlayer = $MusicPlayer
@onready var SoundEffectPlayer : AudioStreamPlayer = $SoundEffectPlayer

@export var rhythmGameNode : Node2D

# Settings
@export var noteSkin : String = "res://assets/images/notes/quarter_note.png"
@export var noteSound : String = "res://assets/sfx/drumstick.ogg"
@export var playerOffset : float = 0.0
@export var character : String = "random"

var currentlyVisibleMenu
func _ready() -> void:
	# Menu Setup
	for button : Button in Buttons.get_children():
		match button.name:
			"RhythmPlay":
				button.pressed.connect(func():
					if currentlyVisibleMenu and currentlyVisibleMenu != Menus.find_child("RhythmPlay"):
						currentlyVisibleMenu.hide()
					currentlyVisibleMenu = Menus.find_child("RhythmPlay")
					currentlyVisibleMenu.visible = !currentlyVisibleMenu.visible)
			"Story":
				pass
			"Settings":
				button.pressed.connect(func():
					if currentlyVisibleMenu and currentlyVisibleMenu != Menus.find_child("Settings"):
						currentlyVisibleMenu.hide()
					currentlyVisibleMenu = Menus.find_child("Settings")
					currentlyVisibleMenu.visible = !currentlyVisibleMenu.visible)

	# Rhythm Play Song Setup
	for chart in DirAccess.get_files_at("res://src/charts/"):
		var data = _loadJSON("res://src/charts/".path_join(chart))
		if data != null:
			var rhythmPlayMenuContainer : VBoxContainer = Menus.find_child("RhythmPlay").find_child("VBoxContainer")
			var songButtonTemplate : Button = rhythmPlayMenuContainer.find_child("SongTemplate")

			var songButtonClone : Button = songButtonTemplate.duplicate()
			songButtonClone.text = data["songName"] + " // " + data["artistName"]
			songButtonClone.pressed.connect(func():
				MainMenu.process_mode = Node.PROCESS_MODE_DISABLED
				sceneTransition(load("uid://bplt7nhtf4opx"), ["toggleMainMenu"], {"songPath" : "res://src/charts/".path_join(chart)}))
			rhythmPlayMenuContainer.add_child(songButtonClone)
			songButtonClone.show()

	# Settings Setup
	for setting in Menus.find_child("Settings").find_child("VBoxContainer").get_children():
		if setting.is_class("HSplitContainer"):
			match setting.name:
				"AudioOffset":
					var settingsOption : LineEdit = setting.find_child("Options")
					settingsOption.text_submitted.connect(func(newText : String):
						if newText.is_valid_float():
							playerOffset = float(settingsOption.text)
						else:
							settingsOption.text = "Not a valid number!")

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

		# Export Vars
		if "MainGame" in newScene:
			newScene.MainGame = self
		if "chartPath" in newScene:
			newScene.chartPath = data["songPath"]

		# Signals
		if newScene.has_signal("game_concluded"):
			newScene.game_concluded.connect(sceneTransition)

		add_child(newScene)

	SceneTransitionAnim.play_backwards("curtains-close")

func _loadJSON(path : String):
	if not FileAccess.file_exists(path):
		push_error("Chart does not exist!")
		return null
	var jsonData = JSON.parse_string(FileAccess.get_file_as_string(path))
	if jsonData:
		return {
			"song" = jsonData["uid"],
			"songName" = jsonData["title"],
			"artistName" = jsonData["artist"],
		}
