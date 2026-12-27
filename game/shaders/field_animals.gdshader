shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;

// Rodin stock faces +Z. All pivots follow the original model bounds.
uniform sampler2D coat : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 low;
uniform vec3 extent;
uniform bool aquatic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec4 pose; // head pitch / tail phase, glance, stride, stride weight

vec2 turn(vec2 v, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(v.x * c + v.y * s, v.y * c - v.x * s);
}
void vertex() {
	vec3 p = (VERTEX - low) / extent;
	if (aquatic) {
		// The wave travels back from the gills. The eyes stay steady.
		float back = 1.0 - p.z;
		float weight = smoothstep(0.19, 0.94, back);
		float beat = pose.x - back * 3.9;
		float push = sin(beat) * weight;
		VERTEX.x += extent.z * 0.129 * push;
		VERTEX.z += extent.z * 0.021 * push * push;
		NORMAL.zx = turn(NORMAL.zx, -0.48 * weight * cos(beat));
	} else {
		// Fold the neck from the breast while preserving the head and bill.
		float neck = smoothstep(0.93, 1.49, p.z + p.y) * smoothstep(0.45, 0.80, p.z);
		vec3 hinge = low + extent * vec3(0.5, 0.425, 0.563);
		vec3 rel = VERTEX - hinge;
		rel.zy = turn(rel.zy, pose.x * neck);
		rel.zx = turn(rel.zx, pose.y * neck);
		VERTEX = hinge + rel;
		NORMAL.zy = turn(NORMAL.zy, pose.x * neck);
		NORMAL.zx = turn(NORMAL.zx, pose.y * neck);
		float foot = (1.0 - smoothstep(0.08, 0.255, p.y)) * pose.w;
		float side = smoothstep(0.46, 0.54, p.x) * 2.0 - 1.0;
		VERTEX.z += extent.y * 0.105 * foot * side * sin(pose.z);
		VERTEX.y += extent.y * 0.067 * foot * max(0.0, side * cos(pose.z));
		VERTEX.x += extent.x * 0.021 * p.y * sin(pose.z) * pose.w;
	}
}

void fragment() {
	vec3 painted = texture(coat, UV).rgb;
	// Let the named chick keep its plumage and its orange feet.
	float feather = smoothstep(0.22, 0.7, painted.g + painted.b);
	vec3 hue = painted * mix(vec3(1.0), tint, feather);
	ALBEDO = hue * 0.83;
	EMISSION = hue * 0.14;
	ROUGHNESS = 0.92;
}
