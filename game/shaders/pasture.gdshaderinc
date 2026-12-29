// Called by both sides of the dirt/grass boundary. The two texture
// projections de-correlate the brush marks without changing texel size.
vec3 pasture(vec2 p, sampler2D paint) {
	vec2 q=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
	float canopy=noise(q*.18+7.);
	float tufts=noise(q*.9+42.);
	float root=noise(p*3.3+12.);
	float dust=noise(q*12.);
	vec3 leaf=mix(texture(paint,p/2.65).rgb,texture(paint,q/4.7).rgb,.22+.42*tufts);
	float light=smoothstep(.17,.82,.54*canopy+.30*tufts+.16*root);
	// Cooler, shaded patches between the sunny tips. Subdue the yellow
	// in the original meadow painting, especially under the midday sun.
	vec3 low=vec3(.047,.117,.039);
	vec3 high=vec3(.165,.282,.068);
	vec3 field=mix(low,high,light);
	vec3 brush=leaf*mix(vec3(.34,.49,.56),vec3(.66,.75,.57),light);
	vec3 turf=mix(field,brush,.55);
	float dry=smoothstep(.64,.93,.36*root+.44*tufts+.2*dust);
	turf=mix(turf,vec3(.233,.161,.066),dry*.62);
	return turf*(.90+.12*root+.055*dust);
}
