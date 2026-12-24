extends Node
## Small, locally synthesized bells. Each notice also has a visual cue.
var enabled := true
var samples := {}
var voices: Array[AudioStreamPlayer] = []
var cursor := 0

func _ready():
	for i in 3:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	samples["baked"] = _notes([523,659,784], 0.115)
	samples["error"] = _notes([330,247], 0.085)
	samples["sale"] = _notes([880,1175], 0.07)
	samples["ok"] = _notes([587,784], 0.075)
	samples["unlock"] = _notes([587,740,880,1175], 0.095)

func _notes(notes: Array, spacing: float) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(2 * int(rate * (0.36 + spacing * notes.size())))
	for i in int(data.size()/2.0):
		var t := float(i)/rate
		var sample := 0.0
		for j in notes.size():
			var u := t - j*spacing
			if u >= 0.0:
				var phase: float = TAU*u*notes[j]
				sample += (sin(phase)+0.16*sin(phase*2.01))*exp(-13*u)*minf(1.0,u*145)
		data.encode_s16(i*2, int(sample*5150))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = rate
	wave.data = data
	return wave

func play(key: String):
	if enabled and samples.has(key):
		voices[cursor].stream = samples[key]
		voices[cursor].play()
		cursor = (cursor + 1) % voices.size()
