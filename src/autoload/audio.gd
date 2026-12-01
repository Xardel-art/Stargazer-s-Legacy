extends Node

## Master, Music, and SFX buses. Boilers and vents stay visual.
## A short tone previews Music only while the Audio page is open.

var _sfx: AudioStreamPlayer
var _music: AudioStreamPlayer


func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_sfx = AudioStreamPlayer.new()
	_sfx.name = "SfxClick"
	_sfx.bus = "SFX"
	_sfx.stream = _wave(_click_samples(), false)
	add_child(_sfx)
	_music = AudioStreamPlayer.new()
	_music.name = "MusicPreview"
	_music.bus = "Music"
	_music.stream = _wave(_loop_samples(), true)
	add_child(_music)


func play_ui(_id: String) -> void:
	if _sfx == null or _sfx.stream == null:
		return
	_sfx.play()


func set_music_preview(active: bool) -> void:
	if _music == null or _music.stream == null:
		return
	if active:
		if not _music.playing:
			_music.play()
	elif _music.playing:
		_music.stop()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _wave(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var value := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, value)
	wav.data = bytes
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _click_samples() -> PackedFloat32Array:
	var rate := 22050
	var count := 700
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / float(rate)
		samples[i] = sin(TAU * 920.0 * t) * 0.32 * exp(-t * 30.0)
	return samples


func _loop_samples() -> PackedFloat32Array:
	var rate := 22050
	var count := int(rate * 0.7)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / float(rate)
		var pulse := 0.65 + 0.35 * sin(TAU * t / 0.7)
		var tone := sin(TAU * 220.0 * t) * 0.18 + sin(TAU * 330.0 * t) * 0.08
		samples[i] = tone * pulse
	return samples
