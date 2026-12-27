shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// Paint the chest and eyebrow on continuous curved surfaces. The neck and
// the wing joints keep real depth when the duck bends to feed.
uniform bool head = false;
uniform vec3 buff : source_color = vec3(.868, .62, .335);
uniform vec3 dark : source_color = vec3(.55, .312, .159);
uniform vec3 cream : source_color = vec3(1., .898, .653);
varying vec3 skin;
void vertex() {
	skin = VERTEX * 2.;
	if (!head) {
		VERTEX.y += .16 * pow(max(-skin.z, 0.), 3.);
		VERTEX.x *= 1. - .17 * pow(max(-skin.z, 0.), 2.);
	}
}
void fragment() {
	vec3 feather;
	if (head) {
		float y = skin.y - .076 * skin.z + .038 * sin(2.5 * skin.z);
		float band = smoothstep(.012, .04, y) * (1. - smoothstep(.394, .426, y));
		band *= smoothstep(-.86, -.37, skin.z) * smoothstep(.42, .77, abs(skin.x));
		feather = mix(buff, cream, band);
		feather = mix(feather, dark, smoothstep(.37, .411, y));
		feather = mix(feather, cream, smoothstep(.284, .349, -y + .118 * skin.z));
	} else {
		float belly = smoothstep(.176, .218, skin.z - .25 * skin.y);
		feather = mix(buff, cream, belly);
	}
	ALBEDO = feather;
	ROUGHNESS = 1.;
}
