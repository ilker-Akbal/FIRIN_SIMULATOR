shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 xy = (UV - 0.5) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec3 top = vec3(0.96,0.89,0.69);
	vec3 bottom = vec3(0.48,0.71,0.64);
	vec3 c = mix(top, bottom, smoothstep(-0.32,1.25,UV.y + xy.x*0.1));
	// Subtle wallpaper diamonds and grain outside the diorama.
	vec2 grid = vec2(xy.x + xy.y*1.55, xy.x - xy.y*1.55) * 5.0;
	vec2 q = abs(fract(grid)-0.5);
	c += (1.0 - smoothstep(0.006,0.014,min(q.x,q.y))) * 0.025;
	c += (1.0 - smoothstep(0.018,0.03,length(q))) * 0.07;
	c += 0.013*(fract(sin(dot(floor(FRAGCOORD.xy), vec2(13.32,84.23)))*451.9)-0.5);
	vec2 offset = (xy-vec2(-0.04,0.18));
	c *= 1.0-0.24*(1.0 - smoothstep(0.18,0.52,length(offset * vec2(0.81,1.65))));
	COLOR=vec4(c,1.0);
}
