extends RefCounted

## Dados pré-renderizados. Cada linha traz o quadro no atlas, o encaixe
## do ombro em pixels e a inclinação de repouso em graus.
const SHEET := preload("res://tests/girafa_vertice/atalaia.png")
const SIZE := Vector2(480, 432)
const CLIPS := {
	&"idle": [7, true, [
		[0, 4.0, -94.0, 0],
		[1, 4.0, -94.6, 0],
		[2, 4.0, -95.0, 0],
		[3, 4.0, -95.2, 0],
		[2, 4.0, -95.0, 0],
		[1, 4.0, -94.6, 0],
		[4, 4.0, -94.0, 0],
		[5, 4.0, -93.4, 0],
		[6, 4.0, -93.0, 0],
		[7, 4.0, -92.8, 0],
		[6, 4.0, -93.0, 0],
		[5, 4.0, -93.4, 0],
	]],
	&"trot": [30, true, [
		[8, 4.0, -92.2, 0],
		[9, 3.2, -92.9, -1.0],
		[10, 2.9, -94.2, -1.4],
		[11, 3.2, -95.4, -1.0],
		[12, 4.0, -95.8, -0.0],
		[13, 4.8, -95.1, 1.0],
		[14, 5.1, -93.8, 1.4],
		[15, 4.8, -92.6, 1.0],
		[16, 4.0, -92.2, 0.0],
		[17, 3.2, -92.9, -1.0],
		[18, 2.9, -94.2, -1.4],
		[19, 3.2, -95.4, -1.0],
		[20, 4.0, -95.8, -0.0],
		[21, 4.8, -95.1, 1.0],
		[22, 5.1, -93.8, 1.4],
		[23, 4.8, -92.6, 1.0],
	]],
	&"aim_in": [24, false, [
		[24, 4.0, -93.0, 0],
		[25, 4.8, -90.8, 1],
		[26, 4.8, -91.8, 1],
		[27, 4.0, -93.0, 0],
	]],
	&"aim": [1, false, [
		[28, 4.0, -94.0, 0],
	]],
	&"aim_out": [20, false, [
		[27, 4.0, -93.0, 0],
		[26, 4.8, -91.8, 1],
		[24, 4.0, -93.0, 0],
	]],
	&"stomp_up": [22, false, [
		[29, 3.7, -94.1, -0.4],
		[30, 2.9, -94.2, -1.4],
		[31, 1.7, -94.5, -3.0],
		[32, 0.3, -94.8, -4.8],
		[33, -0.4, -94.9, -5.8],
	]],
	# A pausa no ápice e a descida completam os 0,4 s do aviso.
	&"stomp": [30, false, [
		[34, -0.6, -94.9, -6],
		[34, -0.6, -94.9, -6],
		[35, 0.9, -94.6, -4],
		[36, 4.0, -92.0, 0],
		[37, 6.3, -89.5, 3],
	]],
	&"crouch": [24, false, [
		[38, 4.8, -91.8, 1],
		[39, 5.5, -88.7, 2],
		[40, 6.3, -85.5, 3],
		[41, 7.1, -83.4, 4],
	]],
	&"land": [25, false, [
		[40, 6.3, -85.5, 3],
		[41, 7.1, -83.4, 4],
		[40, 6.3, -85.5, 3],
		[39, 5.5, -88.7, 2],
		[38, 4.8, -91.8, 1],
		[42, 3.2, -95.2, -1],
		[0, 4.0, -94.0, 0],
	]],
	&"settle": [19, false, [
		[39, 5.5, -88.7, 2],
		[38, 4.8, -91.8, 1],
		[0, 4.0, -94.0, 0],
	]],
	&"leap": [13, false, [
		[43, 0.2, -94.8, -5],
		[44, -0.6, -94.9, -6],
		[45, 0.2, -95.8, -5],
		[46, 1.7, -96.5, -3],
		[47, 4.0, -95.0, 0],
		[48, 6.3, -93.5, 3],
		[49, 7.1, -93.4, 4],
		[50, 7.8, -93.2, 5],
	]],
}


static func make_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for clip: StringName in CLIPS:
		frames.add_animation(clip)
		frames.set_animation_speed(clip, CLIPS[clip][0])
		frames.set_animation_loop(clip, CLIPS[clip][1])
		for row: Array in CLIPS[clip][2]:
			var cell := AtlasTexture.new()
			cell.atlas = SHEET
			cell.region = Rect2(Vector2(row[0] % 8, floori(row[0] / 8.0)) * SIZE, SIZE)
			cell.filter_clip = true
			frames.add_frame(clip, cell)
	return frames
