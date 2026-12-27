shader_type canvas_item;
// Får golvet på brett 3 til å bølgje. Ein shader er eit lite program som
// køyrer på skjermkortet, éin gong for kvar piksel.

const float AMPLITUDE = 2.0; // pikslar

void fragment() {
	// UV.y aukar med 1 for kvar flis, så bølgja er lik i alle flisene. Då ser
	// ingen at bakken hoppar ei heil flis når skjermen skrollar.
	float wave = sin(UV.y * TAU + TIME * 1.6) + 0.5 * sin(UV.y * TAU * 2.0 - TIME * 1.1);
	// Rund av til heile pikslar, elles ser det ikkje ut som pikselgrafikk.
	float offset = floor(wave * AMPLITUDE + 0.5) * TEXTURE_PIXEL_SIZE.x;
	COLOR = texture(TEXTURE, UV + vec2(offset, 0.0));
}
