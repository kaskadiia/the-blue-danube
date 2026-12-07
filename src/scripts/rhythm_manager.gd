extends Node2D

#region Game Setup
signal game_concluded(scene, extraAction : Array,  data : Dictionary) #TODO: more info

@onready var Conductor : AudioStreamPlayer = $Conductor
@onready var SoundEffectPlayer : AudioStreamPlayer = $SoundEffectPlayer
@onready var PrimaryGUI : Control = $GUI
@onready var Hints : Control = $GUI/Hints
@onready var ResultsLayer : CanvasLayer = $ResultsLayer
@onready var Results : Control = $ResultsLayer/GUI
@onready var Canvas : CanvasModulate = $CanvasModulate
@onready var CharacterRhythmSprite : AnimatedSprite2D = $CharacterRhythmSprite
@onready var PauseLayer : CanvasLayer = $PauseLayer
@onready var PauseMenu : Control = $PauseLayer/PauseMenu
@export var MainGame : Node

# Song Information
@export var chartPath : String = ""
var songName : String
var artistName : String
var song : Resource
var bpm : float
var beatsPerBar : float
var songOffset : float
var timingWindows : Dictionary = {
	"Wonderful!" : {"Timing" : 0.05, "Score" : 100, "Color" : "c3a0ee"},
	"Great!" : {"Timing" : 0.1, "Score" : 80, "Color" : "7dcb89"},
	"Okay..." : {"Timing" : 0.15, "Score" : 50, "Color" : "fbd38d"},
}

# Settings
@export var hitSound : Resource
@export var playerOffset : float
@export var blankNote : Resource
@export var character : String = "Rosa" # Default
var charSprites : Dictionary = { # TODO: rhythm char sprite, add more end screen sprites depending on accuracy?
	"Rosa" : {
		"Rhythm" : "rosa_piano",
		"EndScreen" : "uid://du1lm6kk7m2rn"
	},
	"Amalie" : {
		"Rhythm" : "amalie_violin",
		"EndScreen" : "uid://c4q0tt8o1lguw"
	}
}

# Game Information
@export var highCombo : int = 0
var combo : int = 0
@export var score : int = 0
var maxScore : int = 0
@export var accuracy : float = 100.0
@export var noteCounters : Dictionary = {
	"Wonderful!" : 0,
	"Great!" : 0,
	"Okay..." : 0,
	"Misstep..." : 0,
}

var beat : float
var timestamp : float
var nextBeat : float
var nextTimestamp : float
var CHART : Array

func _ready() -> void:
	_loadJSON(chartPath)

	var maxCombo : int = 0
	for note in CHART:
		if note["Side"] != "none":
			maxCombo += 1
			maxScore += timingWindows["Wonderful!"]["Score"] * (1 + clamp((0.01 * (maxCombo - 1)), 0, 1))

	# TODO: Some of ones below should be set from settings in the future!!
		# Hints, note color, skin, hit sound, keybinds, etc.
	# Loading song info and settings
	Conductor.stream = song
	Conductor.volume_linear = MainGame.Settings["Music Volume"]
	SoundEffectPlayer.volume_linear = MainGame.Settings["SFX Volume"]
	blankNote = load("uid://t0wg7ompi67p")
	hitSound = load("uid://xawmpa4byh1x")
	SoundEffectPlayer.stream = hitSound
	playerOffset = MainGame.Settings["Player Offset"]
	DriverLatency = AudioServer.get_output_latency()

	var charDictKey : String = ""
	if character == "Random":
		charDictKey = charSprites.keys().pick_random()
	else:
		charDictKey = character
	Results.find_child("Character").texture = load(charSprites[charDictKey]["EndScreen"])
	CharacterRhythmSprite.animation = charSprites[charDictKey]["Rhythm"]
	CharacterRhythmSprite.sprite_frames.set_animation_speed(charSprites[charDictKey]["Rhythm"], bpm/60)

	for hint : HBoxContainer in Hints.find_child("Keybinds").get_children():
		match hint.name:
			"Left":
				hint.find_child("TextureRect").modulate = Color(0.821, 0.41, 0.605)
			"Right":
				hint.find_child("TextureRect").modulate = Color(0.481, 0.5, 0.872)
			"None":
				hint.find_child("TextureRect").modulate = Color(0.057, 0.091, 0.132)

	await get_tree().create_timer(3).timeout
	renderNotes()
	CharacterRhythmSprite.play()
	create_tween().tween_property(Hints, "modulate:a", 0.0, (60/bpm)*beatsPerBar)
	for i : int in beatsPerBar*2:
		var Combo = PrimaryGUI.find_child("Combo")
		Combo.text = str(6 - i)
		Combo.scale = Vector2(1.1,1.1)
		if comboTween:
			comboTween.kill()
		comboTween = create_tween()
		comboTween.tween_property(Combo, "scale", Vector2(1.0,1.0), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		if i % int(beatsPerBar) == 0:
			SoundEffectPlayer.volume_linear += 0.1
		else:
			SoundEffectPlayer.volume_linear = MainGame.Settings["SFX Volume"]
		SoundEffectPlayer.play()
		await get_tree().create_timer(60/bpm).timeout
	PrimaryGUI.find_child("Combo").text = "0"
	Conductor.play()

	# SONG COMPLETION
	Conductor.finished.connect(func():
		await get_tree().create_timer(3).timeout

		Results.show()
		SoundEffectPlayer.stream = load("uid://ci0bt4rx2jfpu")
		SoundEffectPlayer.process_mode = Node.PROCESS_MODE_ALWAYS
		SoundEffectPlayer.play()

		Canvas.color = Color(0.184, 0.184, 0.184, 1.0)
		Results.position.y += 20
		var resultsTween = create_tween()
		resultsTween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		resultsTween.tween_property(Results, "position:y", Results.position.y - 20, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		self.process_mode = Node.PROCESS_MODE_DISABLED
		ResultsLayer.process_mode = Node.PROCESS_MODE_ALWAYS

		var InfoBoard : NinePatchRect = Results.find_child("InfoBoard")
		InfoBoard.find_child("SongTitle").text = songName
		InfoBoard.find_child("ArtistName").text = artistName
		InfoBoard.find_child("Combo").text = "Highest Combo: " + str(highCombo)
		InfoBoard.find_child("Score").text = "Score: " + str(score)
		InfoBoard.find_child("Accuracy").text = "Accuracy: " + str(accuracy) + "%"

		#ResultsLayer.offset.y += 20
		#create_tween().tween_property(ResultsLayer, "offset", Vector2(0,0), 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		var NotesInfo : NinePatchRect = InfoBoard.find_child("NotesInfo")
		NotesInfo.find_child("Misstep").text = "Misstep: " + str(noteCounters["Misstep..."])
		NotesInfo.find_child("Okay").text = "Okay: " + str(noteCounters["Okay..."])
		NotesInfo.find_child("Great").text = "Great: " + str(noteCounters["Great!"])
		NotesInfo.find_child("Wonderful").text = "Wonderful: " + str(noteCounters["Wonderful!"])

		var Exit : Button = InfoBoard.find_child("Exit")
		Exit.pressed.connect(func():
			Results.process_mode = Node.PROCESS_MODE_DISABLED
			game_concluded.emit(null, ["freeSelf", "toggleMainMenu", "toggleMainMusic"], {"selfNode" : self}))
	)

func _loadJSON(path : String) -> void:
	if not FileAccess.file_exists(path):
		push_error("Chart does not exist!")
		return
	var jsonData = JSON.parse_string(FileAccess.get_file_as_string(path))
	if jsonData:
		song = load(jsonData["uid"])
		songName = jsonData["title"]
		artistName = jsonData["artist"]
		bpm = jsonData["bpm"]
		beatsPerBar = jsonData["beatsPerBar"]
		songOffset = jsonData["songOffset"]
		CHART = jsonData["notes"]

func pauseGame() -> void:
	PauseMenu.show()
	Canvas.color = Color(0.184, 0.184, 0.184, 1.0)
	get_tree().paused = true

	for button : Button in PauseMenu.find_child("Menu").get_children():
		button.pressed.connect(func():
			match button.name:
				"Resume":
					Canvas.color = Color(1.0, 1.0, 1.0, 1.0)
					get_tree().paused = false
					PauseMenu.hide()
				"Exit":
					self.process_mode = Node.PROCESS_MODE_DISABLED
					get_tree().paused = false
					game_concluded.emit(null, ["freeSelf", "toggleMainMenu"], {"selfNode" : self})
			, CONNECT_ONE_SHOT)

#endregion

#region Input Logic
var DriverLatency : float
func _process(_delta: float) -> void:
	timestamp = Conductor.get_playback_position() - AudioServer.get_time_to_next_mix() - DriverLatency - songOffset - playerOffset
	beat = timestamp * (bpm / 60)

	if not CHART.is_empty():
		nextBeat = CHART[0]["Beat"]
		nextTimestamp = (nextBeat / bpm) * 60
		if nextBeat >= lastReadBeat + beatsPerBar:
			renderNotes()
	else:
		nextBeat = -1
		nextTimestamp = Conductor.stream.get_length() + 1.0

	if timestamp >= nextTimestamp + 0.15:
		if CHART[0]["Side"] != "none":
			checkJudgement("Misstep...")
		removeNoteAtZero()


func _input(event: InputEvent) -> void:
	var judge : Callable = func(side : String) -> void:
		for judgement in timingWindows:
			if abs(nextTimestamp - timestamp) <= timingWindows[judgement]["Timing"]:
				if (not CHART.is_empty()) and (side == CHART[0]["Side"] or CHART[0]["Side"] == "any"):
					removeNoteAtZero()
					checkJudgement(judgement)
				else:
					removeNoteAtZero()
					checkJudgement("Misstep...")
				# print(str(timestamp) + " : " + str(nextTimestamp))
				return
		# If none of the judgements land
		checkJudgement("Misstep...")

	if event.is_action_pressed("left_hit"):
		judge.call("left")
	elif event.is_action_pressed("right_hit"):
		judge.call("right")
	elif event.is_action_pressed("pause"):
		if Conductor.playing:
			pauseGame()

var judgementTween : Tween
var comboTween : Tween
var scoreTween : Tween
func checkJudgement(judgement : String) -> void:
	var Combo : Label = PrimaryGUI.find_child("Combo")
	var Score : Label = PrimaryGUI.find_child("Score")
	var Judgement : Label = PrimaryGUI.find_child("Judgement")
	Judgement.text = judgement
	Judgement.position = Vector2(440.0,140.0)
	if judgement != "Misstep...":
		Judgement.modulate = Color(timingWindows[judgement]["Color"])
	else:
		Judgement.modulate = Color("ff648c")
	Judgement.modulate.a = 1.0

	# Judgement tween
	if judgementTween:
		judgementTween.kill()
	judgementTween = create_tween()
	judgementTween.tween_property(Judgement, "position", Vector2(Judgement.position.x, Judgement.position.y - 5.0), 0.5)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_OUT)
	judgementTween.finished.connect(func():
		judgementTween.stop()
		judgementTween.tween_property(Judgement, "modulate:a", 0.0, 1)
		judgementTween.play()
	)

	# GUI texts
	noteCounters[judgement] += 1
	if ["Okay...","Misstep..."].find(judgement) == -1:
		combo += 1
		score += roundi(timingWindows[judgement]["Score"] * (1 + clamp((0.01 * (combo - 1)), 0, 1)))
	elif judgement == "Misstep...":
		combo = 0
	if combo >= highCombo:
		highCombo = combo
	Combo.scale = Vector2(1.1,1.1)
	if comboTween:
		comboTween.kill()
	comboTween = create_tween()
	comboTween.tween_property(Combo, "scale", Vector2(1.0,1.0), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Score.position.y = 524.0
	if scoreTween:
		scoreTween.kill()
	scoreTween = create_tween()
	scoreTween.tween_property(Score,  "position:y", Score.position.y + 2.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if maxScore != 0:
		var accCalculation : float = (float(score) / maxScore) * 100
		accuracy = snappedf(accCalculation, 0.01)

	PrimaryGUI.find_child("Combo").text = str(combo)
	PrimaryGUI.find_child("Score").text = str(score)

	# print(str(nextBeat) + " : " + str(lastReadBeat + beatsPerBar))

func removeNoteAtZero() -> void:
	if not CHART.is_empty():
		CHART.remove_at(0)
#endregion

#region Note Rendering
# TODO: Render TWO bars instead of one?!?? :shock: :woah: (more readability)
# TODO: empty bars will not render!
const notesRenderAtY : int = 648
var lastReadBeat : float
var currentlyRenderedNotes : Array[Sprite2D] = []
func renderNotes() -> void:
	tweenNoteTransparency(currentlyRenderedNotes.duplicate(), 0.0, true)
	currentlyRenderedNotes.clear()

	var notesToRender : Array = []
	var shortestNoteInterval : float = beatsPerBar
	if not CHART.is_empty():
		lastReadBeat = CHART[0]["Beat"]

		# Reading the bar
		var prevNote : float
		for note in CHART:
			if prevNote:
				if shortestNoteInterval > note["Beat"] - prevNote:
					shortestNoteInterval = note["Beat"] - prevNote
			prevNote = note["Beat"]
			if note["Beat"] >= lastReadBeat + beatsPerBar:
				break
			notesToRender.append(note)

		# Rendering notes
		var totalNotes : float = beatsPerBar / shortestNoteInterval
		if totalNotes == 1.0:
			totalNotes = beatsPerBar
		var lengthOfScreen = get_viewport_rect().size.x
		var spacing = lengthOfScreen / (totalNotes + 1)
		for i in totalNotes:
			var visibleNote : Sprite2D = Sprite2D.new()
			visibleNote.name = "Note"
			visibleNote.texture = blankNote
			visibleNote.position = Vector2(spacing * (i + 1), notesRenderAtY + 10)
			visibleNote.scale = Vector2(75,75) / visibleNote.get_rect().size

			if not notesToRender.is_empty():
				if i * shortestNoteInterval == notesToRender[0]["Beat"] - lastReadBeat:
					if notesToRender[0]["Side"] == "right":
						visibleNote.modulate = Color(0.481, 0.5, 0.872)
					elif notesToRender[0]["Side"] == "left":
						visibleNote.modulate = Color(0.821, 0.41, 0.605)
					elif notesToRender[0]["Side"] == "none":
						visibleNote.modulate = Color(0.057, 0.091, 0.132)
					notesToRender.remove_at(0)
				else:
					visibleNote.modulate = Color(0.057, 0.091, 0.132)
			else:
				visibleNote.modulate = Color(0.057, 0.091, 0.132)
			visibleNote.modulate.a = 0.0

			add_child(visibleNote)
			currentlyRenderedNotes.append(visibleNote)

		tweenNoteTransparency(currentlyRenderedNotes.duplicate(), 1.0, false)
	else:
		push_warning("Chart is empty! No notes to render.")

func tweenNoteTransparency(noteTable : Array[Sprite2D], alpha : float = 1.0, queueFree : bool = true) -> void:
	var delay : float = 60 / (bpm * beatsPerBar)
	for i in noteTable:
		await get_tree().create_timer(delay/2).timeout
		var noteTween : Tween = create_tween()
		noteTween.tween_property(i, "modulate:a", alpha, delay)\
			.set_trans(Tween.TRANS_CUBIC)\
			.set_ease(Tween.EASE_IN_OUT)
		noteTween.parallel().tween_property(i, "position", Vector2(i.position.x, i.position.y - 10), delay)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_IN_OUT)
		noteTween.finished.connect(func():
			if not i.is_queued_for_deletion() and queueFree:
				i.queue_free()
				noteTween.kill()
		)
#endregion
