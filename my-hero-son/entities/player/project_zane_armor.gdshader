shader_type canvas_item;

// Metal frio mais legível, preservando os tons quentes do rosto, cabelo e energia.
// A textura é amostrada antes da modulação para preservar flashes de dano e carga.
varying vec4 sprite_tint;

void vertex() {
    sprite_tint = COLOR;
}

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    vec3 rgb = tex.rgb;
    float hi = max(max(rgb.r, rgb.g), rgb.b);
    float lo = min(min(rgb.r, rgb.g), rgb.b);
    bool metal = rgb.r <= rgb.b + 0.008 && rgb.g >= rgb.r - 0.024
        && hi - lo <= 0.19 && hi >= 0.085 && hi <= 0.88;
    // Os contornos escuros adjacentes à pele/cabelo fazem parte do rosto.
    if (metal && hi < 0.40) {
        for (int y = -2; y <= 2; y++) {
            for (int x = -2; x <= 2; x++) {
                vec4 near_pixel = texture(TEXTURE, UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE);
                if (near_pixel.a > 0.1 && near_pixel.r > near_pixel.g + 0.051
                    && near_pixel.r > near_pixel.b + 0.078) {
                    metal = false;
                }
            }
        }
    }
    if (metal) {
        float l = dot(rgb, vec3(0.24, 0.64, 0.12));
        vec3 dark = vec3(0.086, 0.098, 0.133);
        vec3 graphite = vec3(0.224, 0.267, 0.329);
        vec3 steel = vec3(0.498, 0.561, 0.627);
        vec3 silver = vec3(0.882, 0.910, 0.929);
        if (l < 0.22) {
            rgb = mix(dark, graphite, clamp((l - 0.07) / 0.15, 0.0, 1.0));
        } else if (l < 0.47) {
            rgb = mix(graphite, steel, (l - 0.22) / 0.25);
        } else {
            rgb = mix(steel, silver, clamp((l - 0.47) / 0.39, 0.0, 1.0));
        }
    }
    COLOR = vec4(rgb, tex.a) * sprite_tint;
}
