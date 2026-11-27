extends Node2D

@onready var Conductor : AudioStreamPlayer = $Conductor
@onready var SoundEffectPlayer : AudioStreamPlayer = $SoundEffectPlayer

@export var song : Resource 
@export var bpm : float
@export var beatsPerBar : float

@export var hitSound : Resource
@export var playerOffset : float
@export var timingWindows : Dictionary = { # defaults
	"Beautiful" : 0.025,
	"Perfect" : 0.05,
	"Great" : 0.1,
	"Okay" : 0.15,
}

var beat : float
var timestamp : float
var nextBeat : float
var nextTimestamp : float

var CHART : Array = [3,6,9,12,15,18,21]

func _ready() -> void:
	song = load("uid://dr51ygyo3qs1c")
	hitSound = load("uid://bhvhrk063r1h7")
	
	Conductor.stream = song
	bpm = 128.0
	beatsPerBar = 3.0
	# TODO: The ones below should be set from settings in the future!!
	SoundEffectPlayer.stream = hitSound
	playerOffset = 0.3
	
	await get_tree().create_timer(3).timeout
	for i in beatsPerBar:
		SoundEffectPlayer.play()
		await get_tree().create_timer(60/bpm).timeout
	
	Conductor.play()

# TODO: Offset and related things on the timestamp
func _process(_delta: float) -> void:
	timestamp = Conductor.get_playback_position() - playerOffset # I LOVE MY BLUETOOTH HEADPHONES WITH 0.3s OF DELAY
	beat = timestamp * (bpm / 60)
	
	if not CHART.is_empty():
		nextBeat = CHART[0]
		nextTimestamp = (nextBeat / bpm) * 60
	else:
		push_warning("This chart has no further notes!")
	
	if timestamp >= nextTimestamp + 0.15:
		removeNoteAtZero()

# TODO: Second inputs | Accuracy visual
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("hit"):
		for judgement in timingWindows:
			if abs(nextTimestamp - timestamp) <= timingWindows[judgement]:
				print(judgement)
				removeNoteAtZero()
				print(str(timestamp) + " : " + str(nextTimestamp))
				return
		# If none of the judgements land
		print("Misstep")

func removeNoteAtZero() -> void:
	if not CHART.is_empty():
		CHART.remove_at(0)
