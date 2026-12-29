shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;
// Tint the original Rodin albedo only on these lakeside batches. The dry
// village instances keep their own material even though the mesh is shared.
uniform sampler2D painted_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float water_level;
uniform bool grass;
varying float elevation;
varying float shade;

void vertex() {
	elevation = (MODEL_MATRIX * vec4(VERTEX, 1.)).y - water_level;
	shade = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(7.93,2.52))) * 147.41);
}

void fragment() {
	vec3 paint = texture(painted_tex, UV).rgb;
	float damp = 1. - smoothstep(-.015, .075, elevation);
	float submerged = 1. - smoothstep(-.33, .02, elevation);
	vec3 tint = grass ? vec3(.26,.51,.35) : vec3(.67,.67,.62);
	tint *= mix(.62,1.16,shade);
	tint *= mix(vec3(1.),vec3(.42,.61,.62),damp);
	tint *= mix(vec3(1.),vec3(.23,.63,.69),submerged);
	ALBEDO = paint*tint;
	ROUGHNESS = 1.;
}
