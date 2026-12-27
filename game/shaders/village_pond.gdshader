shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
uniform bool field = false;
uniform sampler2D bed_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 pens;
uniform float bed_y = 0.0;
varying vec2 water_xz;
void vertex() {
	water_xz = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}
void fragment() {
	vec2 p = water_xz;
	float tide = TIME * .81;
	float roll = sin(dot(p, vec2(.83, .52)) + tide);
	float reed = sin(p.x * .8 + sin(p.y * .6) * 2. + roll * .5) * .057;
	float ring = field ? .51 : UV.x;
	vec3 teal = mix(vec3(.025, .236, .27), vec3(.198, .551, .45), smoothstep(.045, 1., ring + reed));
	vec2 q = p + vec2(.25 * roll, .214 * sin(p.x * 1.18 + tide));
	float lane = sin(q.y * 9.1 + .65 * sin(q.x * 2.6 - tide) + tide * .83);
	float taper = sin(dot(q, vec2(2.22, 5.31)) - tide) + .68 * sin(dot(q, vec2(-2.85, 1.45)) + tide);
	float crest = smoothstep(.63, .996, lane) * smoothstep(.25, 1.24, taper);
	float bright = sin(dot(q, vec2(8.1, 1.38)) + 1.05 * cos(p.y * 4.4 - tide)) * .54;
	bright += .5 * sin(q.y * 5.13 + q.x * 1.6 - tide * .93);
	float close = 1. - smoothstep(.06, .4, length(fwidth(p)));
	teal += vec3(.02, .036, .04) * roll;
	teal += vec3(.14, .201, .179) * close * smoothstep(.78, .99, bright);
	teal += vec3(.31, .34, .292) * close * crest;
	teal = mix(teal, vec3(.62, .87, .671), smoothstep(.949, 1., ring + roll * .012));
	ALBEDO = teal;
	EMISSION = teal * .146;
	// Only the upper few centimetres of the nursery are clear. At the
	// pond bed the original opaque colour hides the terrain underneath.
	ALPHA = 1.0;
	vec2 d = min(abs(p - pens.xy), abs(p - pens.zw));
	if (!field && d.x < 1.43 && d.y < 1.22) {
		float depth = textureLod(bed_depth, SCREEN_UV, 0.0).x;
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, depth));
		vec4 hit = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
		float world_y = (INV_VIEW_MATRIX * vec4(hit.xyz / hit.w, 1.0)).y;
		float clear = smoothstep(bed_y + .005, bed_y + .045, world_y);
		ALPHA -= clear * (.76 - crest * .18);
	}
}
