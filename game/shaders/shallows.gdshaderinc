// Project the light onto the hit on the lake bed, not onto the camera or
// the water plane. Moving focal points make the filaments stretch and join.
float shoal_light(vec2 bed, float t, float footprint) {
	vec2 q = bed * vec2(1.23,1.58);
	q += .183 * sin(q.yx * 3.06 + t * vec2(.61,-.73))
		+ .066 * cos(q * 5.4 + q.yx * 4.1 - t*.84);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	vec2 nearest = vec2(6.);
	for (int i=-1; i<=1; i++) {
		for (int j=-1; j<=1; j++) {
			vec2 offset = vec2(float(i),float(j));
			float seed = water_hash(cell + offset) * TAU;
			vec2 anchor = .5 + .31 * cos(vec2(seed,seed*3.) + t * vec2(.47,-.53));
			vec2 v = offset + anchor - f;
			float r = dot(v,v);
			nearest = vec2(min(nearest.x,r), min(nearest.y,max(nearest.x,r)));
		}
	}
	float ridge = sqrt(nearest.y) - sqrt(nearest.x);
	float width = .080 + footprint*.74;
	float strand = (1.-smoothstep(.0,width,ridge)) * (.069/width);
	float halo = 1.-smoothstep(.0,.20+footprint,ridge);
	float flash = water_noise(q*.91 - t*.22)*.57 + water_noise(bed*1.5+t*.08)*.43;
	float flicker = .08+1.22*smoothstep(.34,.81,flash);
	return (strand+.24*halo) * flicker * (1.-smoothstep(.09,.35,footprint));
}

// A broken advancing lip and a quieter following ripple. The phase drifts
// along the bank so that the whole perimeter never pulses in unison.
float lapping_edge(float inland, vec2 p, float t, float flow, float pixel) {
	float patch = water_noise(p*.68);
	float phase = t*1.36 + dot(p,vec2(.57,-.32)) + patch*2.;
	float wash = .5+.5*sin(phase);
	float fleck = water_noise(p*4.6+vec2(.32,-.14)*t);
	float reach = inland + .105 + .53*(1.-wash) + (patch-.5)*.21 + (fleck-.5)*.09;
	float width = .041 + .067*flow;
	float lip = 1.-smoothstep(width*.32, width+pixel, abs(reach));
	float wake = 1.-smoothstep(.0,.035+pixel,abs(reach+.21+patch*.14));
	float lace = smoothstep(.19,.63,.31*flow+.48*fleck+.21*patch);
	return (lip*(.32+.68*wash)+wake*.31)*lace*width/(width+.48*pixel);
}
