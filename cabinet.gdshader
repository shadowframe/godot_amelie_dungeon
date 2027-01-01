shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 accent : source_color = vec3(0.25, 0.9, 1.0);
uniform float offset = 0.0;

void fragment() {
	vec2 pixel = floor(UV * vec2(32.,20.));
	float t = TIME + offset;
	vec3 ink = vec3(0.018,0.012,0.065);
	float star = fract(sin(dot(vec2(pixel.x, floor(pixel.y - t * 5.)), vec2(17.,41.))) * 1721.);
	if (star > 0.96) ink += vec3(0.45);
	float x = floor(15. + sin(t * 2.2) * 10.);
	vec2 ship = vec2(abs(pixel.x-x), pixel.y-14.);
	if (ship.x <= ship.y && ship.y <= 3.) ink = accent;
	if (ship.x == 0. && mod(14.-pixel.y-floor(t*16.),7.) < 1. && pixel.y<14.) ink=vec3(1.,0.9,0.23);
	vec2 target = pixel - vec2(floor(15.+sin(t*1.6)*9.),5.);
	if (abs(target.x)<4. && abs(target.y)<2.) ink = vec3(1.,0.15,0.34);
	ALBEDO = ink;
}
