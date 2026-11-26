extends Node2D

@onready var Conductor : AudioStreamPlayer = $Conductor

@export var song : Resource = load("uid://dr51ygyo3qs1c")
@export var bpm : float = 128.0
@export var playerOffset : float = 0.3

var beat : float
var timestamp : float
var nextBeat : float
var nextTimestamp : float

var TEMPCHART : Array = [3,6,9,12,15,18,21]

func _ready() -> void:
	Conductor.stream = song
	Conductor.play()

# TODO: Offset and related things on the timestamp
func _process(delta: float) -> void:
	timestamp = Conductor.get_playback_position() - playerOffset # I LOVE MY BLUETOOTH HEADPHONES WITH 0.3s OF DELAY
	beat = timestamp * (bpm / 60)
	nextBeat = TEMPCHART[0]
	nextTimestamp = (nextBeat / bpm) * 60
	
	if timestamp >= nextTimestamp + 0.5:
		TEMPCHART.remove_at(0)

# TODO: Second inputs | Accuracy
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("hit"):
		if abs(nextTimestamp - timestamp) <= 0.5:
			print("yayay")
			TEMPCHART.remove_at(0)
		else:
			print("aaa")
		print(str(timestamp) + " : " + str(nextTimestamp))
