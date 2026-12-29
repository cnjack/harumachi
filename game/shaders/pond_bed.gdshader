shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
#include "res://shaders/shore_sediment.gdshaderinc"

varying vec2 bed_xz;
void vertex() {
	bed_xz = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}
void fragment() {
	// This solid sand pass also provides the depth behind transparent water.
	if (UV.x > clamp(beach_limit(bed_xz) - .30, .32, 1.87)) discard;
	ALBEDO = sediment(bed_xz, UV.x + .16);
	ROUGHNESS = 1.;
}
