shader_type spatial;
// World-space grid for the flat test track. Values are set on the material in the scene.

uniform vec4 base_color : source_color;
uniform vec4 line_color : source_color;
uniform vec4 major_line_color : source_color;
uniform float cell_size;      // meters between thin lines
uniform int major_every;      // a thick line every N cells
uniform float line_width;     // in pixels (screen-space, via fwidth)

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grid_line(vec2 p, float size, float width) {
	vec2 g = abs(fract(p / size - 0.5) - 0.5) / fwidth(p / size);
	return 1.0 - clamp(min(g.x, g.y) / width, 0.0, 1.0);
}

void fragment() {
	vec2 p = world_pos.xz;
	float minor = grid_line(p, cell_size, line_width);
	float major = grid_line(p, cell_size * float(major_every), line_width * 1.5);
	vec3 col = mix(base_color.rgb, line_color.rgb, minor);
	col = mix(col, major_line_color.rgb, major);
	ALBEDO = col;
	ROUGHNESS = 0.9;
}
