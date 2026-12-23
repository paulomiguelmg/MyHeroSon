extends RefCounted
## Dados do esqueleto projetados na mesma câmera de solar.png.
## Cada quadro registra x e y da bacia em pixels de jogo e o ângulo em graus
## do eixo bacia–nuca. Os quadros de corrida usam a câmera lateral de 6°.
const POSES: Array[Vector3] = [
	Vector3(-0.83, -24.96, -81.87), Vector3(-1.03, -24.72, -81.86), Vector3(-1.51, -24.11, -81.88),
	Vector3(-2.14, -23.32, -81.98), Vector3(-2.75, -22.52, -82.15), Vector3(-3.21, -21.91, -82.36),
	Vector3(-3.47, -21.46, -82.97), Vector3(-3.64, -21.09, -84.1), Vector3(-3.72, -20.83, -85.33),
	Vector3(-3.74, -20.74, -86.28), Vector3(-3, -21.4, -86.46), Vector3(-1.6, -22.36, -86.25),
	Vector3(-0.03, -22.86, -85.62), Vector3(1.54, -23.08, -83.75), Vector3(2.72, -22.83, -80.93),
	Vector3(3.62, -22.3, -78.22), Vector3(4.29, -21.49, -75.55), Vector3(4.57, -20.74, -73.56),
	Vector3(4.55, -20.28, -72.59), Vector3(4.44, -19.95, -72.01), Vector3(4.16, -19.83, -71.8),
	Vector3(3.63, -20, -72.37), Vector3(2.95, -20.44, -73.82), Vector3(2.26, -21, -75.78),
	Vector3(1.59, -21.62, -78.13), Vector3(0.91, -22.33, -80.94), Vector3(0.26, -23.06, -83.89),
	Vector3(-0.3, -23.73, -86.63), Vector3(-0.8, -24.34, -89.09), Vector3(-1.26, -24.94, -91.39),
	Vector3(-1.59, -25.49, -93.38), Vector3(-1.72, -25.94, -94.95), Vector3(-1.71, -26.24, -95.92),
	Vector3(-1.61, -26.41, -96.31), Vector3(-1.37, -26.46, -96.39), Vector3(-0.85, -26.22, -94.66),
	Vector3(0, -25.55, -90.87), Vector3(1.26, -24.37, -85.78), Vector3(2.61, -22.95, -79.97),
	Vector3(3.84, -21.41, -73.85), Vector3(4.75, -20.02, -68.53), Vector3(4.92, -19.11, -65.25),
	Vector3(4.81, -18.59, -63.94), Vector3(4.64, -18.4, -63.93), Vector3(4.28, -18.37, -63.89),
	Vector3(3.98, -18.4, -63.84), Vector3(3.82, -18.42, -64.04), Vector3(3.71, -18.49, -64.65),
	Vector3(3.61, -18.64, -65.52), Vector3(3.46, -18.89, -66.53), Vector3(3.21, -19.24, -67.55),
	Vector3(2.84, -19.74, -68.63), Vector3(2.39, -20.36, -69.87), Vector3(1.89, -21.05, -71.22),
	Vector3(1.39, -21.74, -72.61), Vector3(0.92, -22.4, -73.99), Vector3(0.53, -22.95, -75.28),
	Vector3(0.2, -23.43, -76.6), Vector3(-0.12, -23.89, -78.04), Vector3(-0.4, -24.31, -79.46),
	Vector3(-0.63, -24.65, -80.68), Vector3(-0.78, -24.88, -81.54), Vector3(-0.83, -24.96, -81.87),
	Vector3(-0.83, -24.96, -81.87), Vector3(-0.83, -25.17, -82.63), Vector3(-0.83, -25.33, -83.22),
	Vector3(-0.83, -25.41, -83.49), Vector3(-0.83, -25.39, -83.4), Vector3(-0.83, -25.26, -82.96),
	Vector3(-0.83, -25.07, -82.26), Vector3(-0.83, -24.85, -81.48), Vector3(-0.83, -24.66, -80.78),
	Vector3(-0.83, -24.53, -80.33), Vector3(-0.83, -24.51, -80.24), Vector3(-0.83, -24.59, -80.52),
	Vector3(-0.83, -24.75, -81.11), Vector3(0, -26.09, -76.55), Vector3(0, -25.36, -76.58),
	Vector3(0, -24.66, -76.64), Vector3(0, -24.19, -76.73), Vector3(0, -24.06, -76.82),
	Vector3(0, -24.31, -76.89), Vector3(0, -24.87, -76.91), Vector3(0, -25.6, -76.89),
	Vector3(0, -26.3, -76.82), Vector3(0, -26.77, -76.73), Vector3(0, -26.9, -76.64),
	Vector3(0, -26.65, -76.58), Vector3(0, -26.09, -76.55), Vector3(0, -25.36, -76.58),
	Vector3(0, -24.66, -76.64), Vector3(0, -24.19, -76.73), Vector3(0, -24.06, -76.82),
	Vector3(0, -24.31, -76.89), Vector3(0, -24.87, -76.91), Vector3(0, -25.6, -76.89),
	Vector3(0, -26.3, -76.82), Vector3(0, -26.77, -76.73), Vector3(0, -26.9, -76.64),
	Vector3(0, -26.65, -76.58),
]


static func sample(sprite: AnimatedSprite2D) -> Vector3:
	if sprite.animation == &"brace":
		# A descida só começa depois de o canhão chegar ao ombro.
		return POSES[0]
	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame) as AtlasTexture
	if frame == null:
		return POSES[0]
	var cell := Vector2i(frame.region.position / frame.region.size)
	return POSES[cell.y * 10 + cell.x]
