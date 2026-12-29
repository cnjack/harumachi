// Shared by the opaque lake floor, the sand above it and the village pond.
// Distances are in metres, positive on land. Keep grains fixed to the bed.
uniform sampler2D shore_sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

vec3 sediment_seed(vec2 cell) {
	vec3 h = fract(cell.xyx * vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.xxy + h.yzz) * h.zyx);
}

float shoal_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(sediment_seed(i).x, sediment_seed(i + vec2(1,0)).x, f.x),
			mix(sediment_seed(i + vec2(0,1)).x, sediment_seed(i + 1.).x, f.x), f.y);
}

// A few dark chips in each pocket of silt, with a sunlit lip. Filter out
// subpixel scales from the continuous coordinates, never the cell index.
float grit(vec2 p, float density) {
	vec3 seed = sediment_seed(floor(p));
	vec2 v = fract(p) - .5 + (seed.xy - .5) * .43;
	v.y += v.x * (seed.x - .5);
	float radius = .064 + .154 * seed.y * seed.y;
	float d = length(v * vec2(.95, 1.27)) / radius;
	float aa = max(.08, length(fwidth(p)) / radius);
	float pebble = 1. - smoothstep(.86 - .5*aa, 1. + .5*aa, d);
	float rim = smoothstep(.1, .85, (v.x-v.y) / radius);
	return pebble * (1. - smoothstep(.8, 2.6, aa)) * step(seed.z, density) * (.69 - rim * .93);
}

float beach_limit(vec2 p) {
	return 1.37 + 1.62*(shoal_noise(p*.18)-.5) + .91*(shoal_noise(p*.74)-.5) + .52*(shoal_noise(p*2.3)-.5)
			+ .20*(shoal_noise(p*11.)-.5);
}

vec3 sediment(vec2 p, float shore) {
	float patch = shoal_noise(p * .63 + 7.);
	float scatter = shoal_noise(p * 2.1);
	float suspension = .64*patch + .36*scatter;
	float wet = 1. - smoothstep(-.08, .54, shore + (suspension-.5)*.30);
	vec3 sand = texture(shore_sand, p/2.82).rgb;
	sand = mix(sand, vec3(.75,.568,.30), .22) * (.88 + .21 * patch);
	sand *= mix(vec3(1.), vec3(.49,.56,.56), wet);
	float silt = smoothstep(.42, 2.85, -shore + .86*(patch-.5));
	vec3 bed = mix(sand, sand * vec3(.13,.48,.59), silt);
	float weeds = smoothstep(.48,.77, suspension + (shoal_noise(p * 6.)-.5)*.21);
	bed *= mix(vec3(1.), vec3(.12,.22,.18), weeds * silt);
	float pockets = smoothstep(.36,.77,suspension);
	float chips = grit(p * 3.3, pockets * (.58 + .36*wet)) + grit(p.yx * 9.3, .15+.73*pockets);
	return bed * (1. - clamp(chips,-.16,.86));
}

vec3 sand_verge(vec3 grass, vec2 p, float shore) {
	if (shore > 3.45) return grass;
	float cover = 1. - smoothstep(-.25, .30, shore - beach_limit(p));
	return mix(grass, sediment(p, shore-.49), cover);
}
