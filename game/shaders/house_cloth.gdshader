shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform bool textured = true;
uniform float amplitude = 0.055;
uniform bool pennant = false;
global uniform vec2 wind_direction;
uniform bool physical_anchor = false;
uniform float cloth_top = 1.0;
uniform float cloth_height = 1.0;
global uniform float wind_strength;

void vertex() {
	// Blender-to-glTF V conversion: sewn top is one, free lower edge is zero.
	float free_edge = 1.0 - UV.y;
	if (physical_anchor) free_edge = clamp((cloth_top - VERTEX.y) / cloth_height, 0.0, 1.0);
	// The roadside banner shares one atlas with its pole, crossbar and finial.
	// Pin those by local dimensions, independent of texture seams and rotation.
	if (pennant) {
		free_edge = smoothstep(.09, .76, VERTEX.x) * (1. - smoothstep(3.02, 3.57, VERTEX.y));
		free_edge *= smoothstep(.60, .88, VERTEX.y);
	}
	float weight = free_edge * free_edge;
	float phase = dot(NODE_POSITION_WORLD.xz, vec2(.31, .23));
	float band = dot(NODE_POSITION_WORLD.xz, wind_direction) * .21 - TIME * 1.55;
	float gust = pow(.5 + .5 * sin(band), 2.);
	float travel = VERTEX.x * (pennant ? 5. : 1.4) + free_edge * 1.8;
	float wave = sin(TIME * 1.68 + phase - travel) + .22 * sin(3.77 * TIME - 1.65 * travel + phase);
	float flex = min(1.65, wind_strength) * (.55 + .65 * gust) * amplitude * weight;
	float across = dot(normalize(MODEL_MATRIX[2].xyz), vec3(wind_direction.x, 0., wind_direction.y));
	float billow = pennant ? wave + .35 * across : .63 + .48 * wave;
	VERTEX.z += billow * flex;
	VERTEX.y += abs(billow) * flex * .19;
	VERTEX.x += sin(TIME * .83 + phase) * .23 * flex;
}

void fragment() {
	vec4 colour = albedo_color;
	if (textured) colour *= texture(albedo_tex, UV);
	ALBEDO = colour.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
