shader_type canvas_item;
// Clips a layer to the shape of the food below, to the painted area and to the bites already taken.

uniform sampler2D shape : hint_default_white, filter_linear;
uniform sampler2D paint : hint_default_white, filter_linear;
uniform float aspect = 1.0;
uniform vec3 bites[4];
uniform int bite_count = 0;

void fragment() {
	float visible = texture(shape, UV).a * smoothstep(0.25, 0.75, texture(paint, UV).r);
	for (int i = 0; i < bite_count; i++) {
		float d = distance(vec2(UV.x * aspect, UV.y), vec2(bites[i].x * aspect, bites[i].y));
		visible *= smoothstep(bites[i].z - 0.008, bites[i].z + 0.008, d);
	}
	COLOR.a *= visible;
}
