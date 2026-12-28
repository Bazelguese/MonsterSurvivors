// La posa degli sprite dei nemici (il disegno è uno solo, lo muove il codice):
// da fermo respira, in cammino saltella piegato in avanti, colpito si schiaccia
// e rincula, quando colpisce si gonfia e scatta verso il domatore; chi fluttua
// sta sospeso e ondeggia. La usano lo shader dei nemici e quello delle loro
// ombre, che devono muoversi allo stesso modo.
// Il terzo numero del dato extra d'istanza dice quanto: la parte intera è il
// colpo subito (0-15) più 16 volte il colpo dato (0-15), i decimali quanto
// sta camminando (0 = fermo).

// I numeri dell'animazione arrivano da data/config/sprite_anim.tres.
uniform float anim_time = 0.0;
uniform vec2 tamer_position = vec2(0.0);
// La destra dello schermo sul terreno (x, z): gira con la camera.
uniform vec2 view_right = vec2(1.0, 0.0);
uniform float breath_amount = 0.0;
uniform float breath_seconds = 1.0;
uniform float hop_length = 1.0;
uniform float hop_height = 0.0;
uniform float hop_stretch = 0.0;
uniform float hit_squash = 0.0;
uniform float attack_pop_amount = 0.0;
// Slancio di chi colpisce, rinculo di chi è colpito, piega in corsa e
// schiacciata quando tocca terra (quote del lato dello sprite).
uniform float lunge_distance = 0.0;
uniform float attack_lean = 0.0;
uniform float recoil_distance = 0.0;
uniform float hit_lean = 0.0;
uniform float run_lean = 0.0;
uniform float landing_squash = 0.0;
uniform float hit_shake = 0.0;
// Chi fluttua (uno per ogni sprite della pila: 1 = fluttua) sta sospeso e
// ondeggia invece di saltellare.
uniform float layer_floats[128];
uniform float float_height = 0.0;
uniform float float_bob = 0.0;
uniform float float_bob_seconds = 1.0;

const float FLASH_STEPS = 15.0;
const float POP_SHIFT = 16.0;
const float MOVE_BLEND_MAX = 0.99;
// Ogni nemico respira con un ritardo diverso, per non andare all'unisono.
const float BREATH_OFFSET = 0.618;
// Lo slancio arriva in fondo dopo questa quota del tempo, poi torna indietro piano.
const float STRIKE_PEAK = 0.25;
// Come lo shader dei nemici trova lo sprite nella pila dall'alfa del colore d'istanza.
const float POSE_LAYERS_SCALE = 128.0;

// La posizione di un vertice del riquadro dopo l'animazione, nelle coordinate
// del riquadro. tint e custom sono colore e dato extra dell'istanza.
vec3 enemy_pose(vec3 posed, vec4 tint, vec4 custom, mat4 model, int which) {
	float whole = floor(custom.b);
	float hit = mod(whole, POP_SHIFT) / FLASH_STEPS;
	float pop_left = floor(whole / POP_SHIFT) / FLASH_STEPS;
	float pop = sin(PI * pop_left) * attack_pop_amount;
	// Scatto in avanti veloce, ritorno lento.
	float done = 1.0 - pop_left;
	float strike = pop_left <= 0.0 ? 0.0
			: (done < STRIKE_PEAK ? sin(done / STRIKE_PEAK * PI * 0.5) : cos((done - STRIKE_PEAK) / (1.0 - STRIKE_PEAK) * PI * 0.5));
	float walk = fract(custom.b) / MOVE_BLEND_MAX;
	vec3 origin = (model * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 to_tamer = tamer_position - origin.xz;
	float far = length(to_tamer);
	vec2 toward = far > 0.001 ? to_tamer / far : vec2(1.0, 0.0);
	float side = dot(toward, view_right) >= 0.0 ? 1.0 : -1.0;
	float floats = layer_floats[int(floor(tint.a * POSE_LAYERS_SCALE + 0.5)) - 1];
	float grounded = 1.0 - floats;
	float step_phase = fract(far / hop_length);
	float hop = abs(sin(PI * far / hop_length)) * walk * grounded;
	// Appena toccato terra (inizio e fine di ogni saltello) si schiaccia un attimo.
	float landing = max(0.0, 1.0 - min(step_phase, 1.0 - step_phase) * 8.0) * walk * landing_squash * grounded;
	// Sospeso a mezz'aria, sale e scende piano; man mano che cade a terra
	// (il riquadro si sdraia) scende anche lui.
	float upright = 1.0 - abs(normalize(model[1].xyz).x);
	float hover = floats * upright * (float_height
			+ sin(TAU * (anim_time / float_bob_seconds + float(which) * BREATH_OFFSET)) * float_bob);
	// Di pietra (Horde.STONE_LOOK) non respira.
	float alive = mod(custom.g, 128.0) < 64.0 ? 1.0 : 0.0;
	float breath = alive * sin(TAU * (anim_time / breath_seconds + float(which) * BREATH_OFFSET))
			* breath_amount * (1.0 - walk);
	float tall = 1.0 + breath + hop * hop_stretch - hit * hit_squash + pop - landing;
	float wide = 1.0 - breath * 0.5 - hop * hop_stretch * 0.5 + hit * hit_squash * 0.5 + pop + landing * 0.6;
	// I piedi (bordo basso del riquadro) restano fermi a terra.
	float height = posed.y + 0.5;
	posed.y = height * tall - 0.5 + hop * hop_height + hover;
	posed.x *= wide;
	// La testa va avanti in corsa e nello slancio, indietro quando è colpito.
	posed.x += height * side * (walk * run_lean + strike * attack_lean - hit * hit_lean)
			+ sin(hit * PI * 6.0) * hit * hit_shake;
	// Tutto lo sprite scatta verso il domatore o rincula, sul terreno.
	vec2 shift = toward * (strike * lunge_distance - hit * recoil_distance) * length(model[0].xyz);
	posed += (inverse(model) * vec4(shift.x, 0.0, shift.y, 0.0)).xyz;
	return posed;
}
