shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

uniform float curvature : hint_range(0.0, 10.0) = 7.0;          
uniform float scanline_count : hint_range(100.0, 1000.0) = 450.0; 
uniform float scanline_speed : hint_range(0.0, 5.0) = 0.8;   
uniform float scanline_intensity : hint_range(0.0, 0.5) = 0.12;  
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.0;     
uniform float phosphor_pulse : hint_range(0.0, 0.1) = 0.02;    

float random(vec2 co) {
	return fract(sin(dot(co.xy, vec2(12.9898, 78.233))) * 43758.5453);
}

vec2 curve_uv(vec2 uv) {
	vec2 centered = uv * 2.0 - 1.0;
	vec2 offset = abs(centered.yx) / vec2(curvature, curvature);
	centered += centered * offset * offset;
	return centered * 0.5 + 0.5;
}

void fragment() {
	vec2 uv = curve_uv(SCREEN_UV);
	

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		if (glitch_intensity > 0.0) {
			float shake = (random(vec2(TIME, uv.y)) - 0.5) * 0.12 * glitch_intensity;
			if (random(vec2(TIME * 0.5, 0.0)) < glitch_intensity * 0.4) { 
				uv.x += shake; 
			}
		}

		float ab_amount = 0.0012 + (glitch_intensity * 0.005);
		vec4 col;
		col.r = texture(screen_texture, uv + vec2(ab_amount, 0.0)).r;
		col.g = texture(screen_texture, uv).g;
		col.b = texture(screen_texture, uv - vec2(ab_amount, 0.0)).b;
		col.a = 1.0;

		float scanlines = sin(uv.y * scanline_count) * scanline_intensity;
		col.rgb -= vec3(scanlines);

		float beam = sin((uv.y * 3.0) - (TIME * scanline_speed)) * 0.04;
		col.rgb += vec3(beam);

		float noise = (random(uv + vec2(TIME)) - 0.5) * 0.03;
		float pulse = sin(TIME * 3.0) * phosphor_pulse;
		col.rgb += vec3(noise + pulse);

		vec2 vignette_uv = uv * (1.0 - uv.yx);
		float vignette = clamp(pow(vignette_uv.x * vignette_uv.y * 18.0, 0.25), 0.0, 1.0);
		col.rgb *= vignette;

		COLOR = col;
	}
}