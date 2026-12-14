shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.6;
uniform float time_scale : hint_range(0.1, 5.0) = 1.5;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

float rand(vec2 co) {
	return fract(sin(dot(co.xy ,vec2(12.9898,78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float time = TIME * time_scale;
	
	// 1. Искривление луча кинескопа (CRT Curvature)
	vec2 center_uv = uv - 0.5;
	float r2 = dot(center_uv, center_uv);
	uv += center_uv * (r2 * 0.04 * intensity);
	
	vec3 col = vec3(0.0);
	
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		col = vec3(0.0);
	} else {
		// 2. Хроматическая аберрация (смещение RGB-каналов)
		float glitch_line = step(0.98, rand(vec2(floor(time * 10.0), floor(uv.y * 40.0))));
		float r_shift = uv.x + (rand(vec2(time, 0.0)) - 0.5) * 0.02 * intensity * glitch_line;
		float b_shift = uv.x - (rand(vec2(time, 1.0)) - 0.5) * 0.02 * intensity * glitch_line;
		
		float red = texture(screen_texture, vec2(r_shift, uv.y)).r;
		float green = texture(screen_texture, uv).g;
		float blue = texture(screen_texture, uv).b;
		col = vec3(red, green, blue);
		
		// 3. Линии развертки (Scanlines)
		float scanline = sin(uv.y * 800.0 + time * 10.0) * 0.08 * intensity;
		col -= scanline;
		
		// 4. Шумы пленки
		float noise = (rand(uv * time) - 0.5) * 0.15 * intensity;
		col += noise;
		
		// 5. Мрачный багровый оттенок для 4 раунда
		col.r *= (1.0 + 0.15 * intensity);
		col.gb *= (1.0 - 0.1 * intensity);
	}
	
	COLOR = vec4(col, 1.0);
}
