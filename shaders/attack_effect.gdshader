shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Effetti dei colpi, disegnati su riquadri stesi a terra (uno per effetto, da
// un solo MultiMesh). Niente immagini: fronti, fiammate e bagliori sono
// calcolati qui con del rumore. I colori si sommano allo sfondo, così le
// parti forti sembrano luminose.
// Dato extra d'istanza: r = quale effetto, g = a che punto è (0 = appena
// partito, 1 = finito), b = un numero dell'effetto (per i coni metà apertura
// in radianti, per i getti la quota di tempo in cui la punta arriva in fondo),
// a = un numero a caso diverso per ogni colpo.
// Gli effetti che restano a terra si muovono con anim_time, che il sistema
// manda in secondi di gioco: in Focus rallentano.
// Il colore d'istanza è quello dell'elemento.

const float RING = 0.0;    // onda che si allarga (cerchi e coni)
const float BURST = 1.0;   // scoppio: onda, lampo e raggi
const float BEAM = 2.0;    // getto lungo una linea
const float GLOW = 3.0;    // bagliore con crepe (sotto gli spuntoni)
const float FLAMES = 4.0;  // area che brucia (b = 0 cerchio, 1 striscia)
const float VORTEX = 5.0;  // gorgo che gira verso il centro
const float SHIELD = 6.0;  // anello di protezione
const float MIST = 7.0;    // nebbia dentro un cono (b = metà apertura)
const float LURE = 8.0;    // esca: cerchi che corrono verso il centro
const float HEAL = 9.0;    // cura: anelli morbidi e scintille
const float WAVES = 10.0;  // più fronti in fila (b = metà apertura)
// (11 è il bagliore con le crepe senza spuntoni: il sistema manda GLOW)
const float RAIN = 12.0;   // pioggia che resta nel cerchio (Diluvio)
const float TRAP = 13.0;   // tagliola a terra
const float ORB = 14.0;    // sfera della Gemmazione (b = raggio della sfera / raggio dell'area)

// Quanto del riquadro occupa l'area colpita: il resto è margine per l'alone.
const float AREA = 0.85;
// Nel getto: quota della larghezza del riquadro occupata dal getto vero.
const float BEAM_WIDTH = 0.3333;
const float BEAM_MARGIN = 0.05;
// Nelle strisce che bruciano: quota della larghezza occupata dall'area vera.
const float STRIP_WIDTH = 0.7;

uniform float brightness = 1.0;
uniform float anim_time = 0.0;

varying vec4 data;
varying vec3 tint;

void vertex() {
	data = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		value += weight * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		weight *= 0.5;
	}
	return value;
}

// Un fronte sfrangiato che corre dal centro (r = 0) al bordo (r = 1).
// Risponde quanta luce fa; in "inside" scrive quanto si è dietro il fronte.
float front_light(float r, vec2 dir, float t, float seed, out float inside) {
	float fade = 1.0 - t;
	float front = 1.0 - fade * fade * fade;
	float rough = fbm(dir * 2.5 + vec2(seed * 31.0, r * 1.5 - t * 1.2));
	float d = r - front + (rough - 0.5) * 0.24 * (1.0 - t * 0.5);
	float width = mix(0.15, 0.04, t);
	inside = smoothstep(front + 0.02, front - 0.08, r);
	return (exp(-(d * d) / (width * width)) * 1.4 + exp(-(d * d) / (width * width * 12.0)) * 0.35) * pow(fade, 0.7);
}

void fragment() {
	float kind = data.r;
	float t = clamp(data.g, 0.0, 1.0);
	float seed = data.a;
	vec2 p = UV * 2.0 - 1.0;
	float light = 0.0;   // quanta luce
	float white = 0.0;   // quanto tende al bianco
	if (kind < BURST + 0.5) {
		bool burst = kind > RING + 0.5;
		float len = length(p);
		float r = len / AREA;
		vec2 dir = p / max(len, 0.0001);
		float fade = 1.0 - t;
		float front = 1.0 - fade * fade * fade;
		// Il fronte non è un cerchio perfetto: il rumore lo sfrangia.
		float rough = fbm(dir * 2.5 + vec2(seed * 31.0, r * 1.5 - t * 1.2));
		float grain = fbm(dir * 6.0 + vec2(seed * 7.0, r * 3.0 - t * 2.5));
		float d = r - front + (rough - 0.5) * 0.24 * (1.0 - t * 0.5);
		float width = mix(0.15, 0.04, t);
		float ring = exp(-(d * d) / (width * width));
		float halo = exp(-(d * d) / (width * width * 12.0)) * 0.35;
		// Dietro il fronte resta una traccia a chiazze che si spegne.
		float inside = smoothstep(front + 0.02, front - 0.08, r);
		float trail = inside * (0.12 + 0.75 * grain * grain) * pow(fade, 1.5);
		float flash = exp(-r * r * (burst ? 5.0 : 9.0)) * max(1.0 - t * (burst ? 3.0 : 4.5), 0.0);
		if (data.b < 3.1) {
			flash *= 0.3;  // nei coni il lampo alla punta sarebbe un triangolo bianco
		}
		light = (ring * 1.4 + halo) * pow(fade, 0.7) + trail + flash * (burst ? 2.2 : 1.3);
		white = ring * 0.75 * fade + flash;
		if (burst) {
			// Raggi dal centro e una seconda onda più piccola, in ritardo.
			float rays = pow(fbm(dir * 9.0 + vec2(seed * 3.0, 0.0)), 3.0) * 5.0;
			light += rays * smoothstep(front * 1.05, 0.0, r) * fade * fade;
			float late = clamp((t - 0.15) / 0.85, 0.0, 1.0);
			float second = (1.0 - pow(1.0 - late, 3.0)) * 0.65;
			float d2 = r - second + (grain - 0.5) * 0.15;
			light += exp(-(d2 * d2) / 0.006) * 0.8 * (1.0 - late) * step(0.15, t);
		}
		// Coni: fuori dall'apertura non c'è niente, con il bordo sfrangiato.
		if (data.b < 3.1) {
			float off = abs(atan(p.y, p.x)) + (grain - 0.5) * 0.18;
			light *= smoothstep(data.b, data.b - 0.14, off);
		}
		light *= smoothstep(1.0, 0.92, len);
	} else if (kind < BEAM + 0.5) {
		float head_part = max(data.b, 0.01);
		float x = (UV.x - BEAM_MARGIN) / (1.0 - 2.0 * BEAM_MARGIN);
		float head = clamp(t / head_part, 0.0, 1.0);
		float tail = t < head_part ? 1.0 : 1.0 - (t - head_part) / (1.0 - head_part);
		float along = smoothstep(head + 0.02, head - 0.05, x) * smoothstep(-0.02, 0.04, x);
		float w = BEAM_WIDTH * mix(0.2, 1.0, tail);
		float flow = fbm(vec2(x * 9.0 - t * 14.0, p.y * 2.5 + seed * 9.0));
		float v = abs(p.y) + (flow - 0.5) * 0.14;
		float core = smoothstep(w * 0.45, 0.0, v);
		float body = smoothstep(w, w * 0.3, v) * (0.45 + 0.8 * flow);
		float glow = exp(-(v * v) / (w * w * 2.5)) * 0.4;
		float dx = x - head;
		float tip = exp(-(dx * dx) / 0.0015 - (p.y * p.y) / (w * w)) * step(t, head_part) * 1.6;
		light = (core * 1.2 + body + glow) * along * pow(tail, 0.6) + tip;
		white = core * tail + tip;
	} else if (kind > GLOW + 0.5) {
		float len = length(p);
		float r = len / AREA;
		vec2 dir = p / max(len, 0.0001);
		float angle = atan(p.y, p.x);
		float time = anim_time + seed * 10.0;
		// Compare in fretta e sfuma alla fine.
		float life = smoothstep(0.0, 0.06, t) * smoothstep(1.0, 0.85, t);
		if (kind < FLAMES + 0.5) {
			vec2 q = p * 3.0 + seed * 20.0;
			float slow = fbm(q + vec2(0.0, time * 1.6));
			float quick = fbm(q * 2.1 - vec2(time * 0.7, -time * 2.3));
			float fire = slow * 0.6 + quick * 0.6;
			float away = r;
			if (data.b > 0.5) {
				away = max(abs(p.x) / (1.0 - 2.0 * BEAM_MARGIN), abs(p.y) / STRIP_WIDTH);
			}
			float area = smoothstep(1.0, 0.75, away + (slow - 0.5) * 0.35);
			float tongues = smoothstep(0.55, 0.95, fire);
			float embers = step(0.955, noise(p * 16.0 + vec2(seed * 5.0, time * 3.0)));
			light = (0.2 + 0.5 * fire + tongues * 0.9 + embers * 1.2) * area * life;
			white = (tongues * 0.7 + embers) * area;
		} else if (kind < VORTEX + 0.5) {
			float bend = (fbm(p * 3.0 + seed * 4.0) - 0.5) * 2.0;
			float arms = pow(0.5 + 0.5 * sin(angle * 3.0 + r * 8.0 + time * 5.0 + bend), 3.0);
			float rings = pow(0.5 + 0.5 * sin(r * 14.0 + time * 7.0), 6.0);
			float core = exp(-r * r * 10.0);
			light = (arms * 0.8 * (0.3 + r) + rings * 0.35 + core * 0.9 + 0.1) * smoothstep(1.0, 0.8, r) * life;
			white = core + arms * rings * 0.5;
		} else if (kind < SHIELD + 0.5) {
			float d = r - 0.82;
			float ring = exp(-(d * d) / 0.004);
			float dashes = 0.6 + 0.4 * sin(angle * 10.0 - time * 3.0);
			float dome = step(r, 0.82) * 0.14 * (0.5 + 0.5 * fbm(p * 4.0 + time * 0.5));
			light = (ring * dashes * 1.3 * (0.75 + 0.25 * sin(time * 6.0)) + exp(-(d * d) / 0.05) * 0.3 + dome) * life;
			white = ring * 0.6;
		} else if (kind < MIST + 0.5) {
			float cloud = fbm(p * 2.5 + vec2(-time * 0.35, seed * 9.0));
			float wisps = fbm(p * 5.0 + vec2(time * 0.2, -time * 0.3));
			float puff = smoothstep(0.35, 0.75, cloud * 0.7 + wisps * 0.5);
			float reach = smoothstep(1.0, 0.8, r + (cloud - 0.5) * 0.3);
			float cone = smoothstep(data.b, data.b - 0.2, abs(angle) + (wisps - 0.5) * 0.25);
			light = (0.18 + 0.55 * puff) * reach * cone * life;
			white = puff * 0.5;
		} else if (kind < LURE + 0.5) {
			float rings = pow(0.5 + 0.5 * sin(r * 10.0 + time * 4.0), 8.0) * smoothstep(1.0, 0.85, r) * 0.5 * (0.3 + 0.7 * r);
			float core = exp(-r * r * 40.0) * 1.5 + exp(-r * r * 8.0) * 0.3 * (0.7 + 0.3 * sin(time * 8.0));
			float d = r - 0.97;
			light = (rings + core + exp(-(d * d) / 0.001) * 0.5) * life;
			white = core;
		} else if (kind < HEAL + 0.5) {
			float fade = 1.0 - t;
			float d = r - t * 0.9;
			float late = max(t - 0.25, 0.0);
			float d2 = r - late * 0.9;
			float rings = exp(-(d * d) / 0.012) + exp(-(d2 * d2) / 0.012) * step(0.25, t) * 0.7;
			float sparkle = step(0.94, noise(p * 12.0 + vec2(seed * 3.0, t * 6.0))) * smoothstep(1.0, 0.3, r);
			light = (rings * 0.9 + exp(-r * r * 3.0) * 0.5 + sparkle * 1.5) * fade;
			white = sparkle + rings * 0.3;
		} else if (kind < WAVES + 0.5) {
			// Tre fronti uno dietro l'altro.
			float grain = fbm(dir * 6.0 + vec2(seed * 7.0, r * 3.0 - t * 2.5));
			for (int i = 0; i < 3; i++) {
				float ti = t * 1.4 - float(i) * 0.2;
				if (ti > 0.0 && ti < 1.0) {
					float inside;
					float wave = front_light(r, dir, ti, seed + float(i) * 0.37, inside);
					light += wave * (1.0 - float(i) * 0.25) + inside * 0.25 * grain * (1.0 - ti);
					white += wave * 0.4 * (1.0 - ti);
				}
			}
			if (data.b < 3.1) {
				light *= smoothstep(data.b, data.b - 0.14, abs(angle) + (grain - 0.5) * 0.18);
			}
		} else if (kind < RAIN + 0.5) {
			// Gocce che cadono a caso nel cerchio: ognuna fa un lampo e un
			// cerchio che si allarga; sotto, un velo d'acqua che scorre.
			float area = smoothstep(1.0, 0.88, r);
			vec2 q = p * 5.0 + seed * 17.0;
			vec2 cell = floor(q);
			vec2 f = fract(q) - 0.5;
			float h = hash(cell);
			float phase = fract(time * 0.9 + h);
			vec2 off = (vec2(hash(cell + 1.7), hash(cell + 3.1)) - 0.5) * 0.5;
			vec2 fo = f - off;
			float d = length(fo) - phase * 0.42;
			float ripple = exp(-(d * d) / 0.0016) * (1.0 - phase) * step(0.3, hash(cell + 5.3));
			float drop = exp(-dot(fo, fo) / 0.003) * smoothstep(0.15, 0.0, phase) * 1.8;
			float sheen = fbm(p * 2.5 + vec2(seed * 5.0, -time * 1.2));
			float rim = exp(-pow(r - 0.97, 2.0) / 0.002) * 0.3;
			light = (0.1 + 0.22 * sheen + ripple * 0.9 + drop + rim) * area * life;
			white = ripple * 0.4 + drop;
		} else if (kind < TRAP + 0.5) {
			// Tagliola vista dall'alto: un anello con i denti verso il centro,
			// che brilla piano.
			float teeth = fract(angle * 12.0 / 6.2831853);
			float tooth_len = 0.28 * (1.0 - abs(teeth * 2.0 - 1.0));
			float d = r - 0.86;
			float ring = exp(-(d * d) / 0.0025);
			float tooth = step(r, 0.86) * smoothstep(0.86 - tooth_len - 0.02, 0.86 - tooth_len + 0.02, r);
			float core = exp(-r * r * 40.0);
			float blink = 0.75 + 0.25 * sin(time * 4.0);
			light = (ring * 1.3 + tooth * 0.7 + core * 0.9 + exp(-(d * d) / 0.03) * 0.2) * blink * life;
			white = ring * 0.5 + core * 0.6;
		} else if (kind < ORB + 0.5) {
			// Una sfera luminosa che pulsa al centro, e un cerchio tenue fin
			// dove arrivano le sue pulsazioni.
			float core_r = max(data.b, 0.05) * (0.85 + 0.15 * sin(time * 6.0));
			float cr = r / core_r;
			float core = exp(-cr * cr * 2.0);
			float halo = exp(-cr * cr * 0.25) * 0.45;
			float d = r - 0.97;
			float edge = exp(-(d * d) / 0.0012) * 0.35;
			float swirl = pow(0.5 + 0.5 * sin(angle * 4.0 - time * 3.0 + r * 6.0), 4.0) * smoothstep(1.0, 0.3, r) * 0.15;
			light = (core * 1.6 + halo + edge + swirl) * life;
			white = core * 0.9;
		}
		light *= smoothstep(1.0, 0.92, max(abs(p.x), abs(p.y)));
	} else {
		// Bagliore con le crepe (sotto gli spuntoni, o da solo per la terra
		// smossa). b = 1: è una striscia invece di un cerchio.
		float len = length(p);
		if (data.b > 0.5) {
			len = max(abs(p.x) / (1.0 - 2.0 * BEAM_MARGIN), abs(p.y) / STRIP_WIDTH) * AREA;
		}
		float r = len / AREA;
		float rise = smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.65, t);
		float lines = smoothstep(0.07, 0.0, abs(fbm(p * 3.5 + seed * 13.0) - 0.5));
		light = (exp(-r * r * 2.2) * 0.45 + lines * smoothstep(1.0, 0.2, r) * 0.9) * rise;
		white = lines * 0.5 * rise;
		light *= smoothstep(1.0, 0.92, len);
	}
	ALBEDO = mix(tint, vec3(1.0), clamp(white, 0.0, 1.0));
	ALPHA = clamp(light * brightness, 0.0, 1.0);
}
