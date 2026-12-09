shader_type canvas_item;

// Rastro do dash/rasante: o quadro do herói puxado para a cor da energia da
// Forma (mantém o desenho, só muda a cor). O alfa vem do sprite e do
// modulate, então o Afterimage some mexendo no modulate.a.
uniform vec4 tint : source_color = vec4(1.0, 0.25, 0.3, 1.0);
// 0 = cores originais, 1 = silhueta de uma cor só.
uniform float tint_strength : hint_range(0.0, 1.0) = 0.65;

void fragment() {
	COLOR = vec4(mix(COLOR.rgb, tint.rgb, tint_strength), COLOR.a * tint.a);
}
