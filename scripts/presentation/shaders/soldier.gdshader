shader_type spatial;
render_mode cull_back;
// UV.x matches the joint enum in troop_mesh.gd, UV.y is the side.
// INSTANCE_CUSTOM: stride, attack phase (2 seated), flash, frost or drum boost.
// Knocked over, the phase is how limp it is, 0 to -1, and the stride its make (the
// whole part) and how hard its limbs are flung (the rest).
#include "res://scripts/presentation/shaders/lamplight.gdshaderinc"
uniform vec3 cloth : source_color = vec3(0.5);
uniform vec3 trim : source_color = vec3(0.3);
uniform int rank = 0;
// Colours of the bands from other lands. INSTANCE_CUSTOM.w has four added for
// the first of them, eight for the second and so on, none for the sect's own.
uniform vec3 band_cloth[16] : source_color;
uniform vec3 band_trim[16] : source_color;

varying vec3 struck;
varying float lit_here;
varying vec2 plate_uv;
varying flat vec3 worn_cloth;
varying flat vec3 worn_trim;

mat3 pitch(float a) {
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(a), sin(a)), vec3(0.0, -sin(a), cos(a)));
}

mat3 yaw(float a) {
	return mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
}

mat3 roll(float a) {
	return mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0));
}

// A number from -1 to 1 for each make and joint.
float chance(float make, float joint) {
	return fract(sin(make * 12.9898 + joint * 78.233) * 43758.5453) * 2.0 - 1.0;
}

void vertex() {
	lit_here = lamplit(MODEL_MATRIX[3].xz);
	int band = int(floor((INSTANCE_CUSTOM.w + 1.5) / 4.0));
	worn_cloth = band > 0 ? band_cloth[band - 1] : cloth;
	worn_trim = band > 0 ? band_trim[band - 1] : trim;
	int part = int(UV.x + 0.5);
	float side = UV.y;
	float stride = INSTANCE_CUSTOM.x;
	float swing = INSTANCE_CUSTOM.y;
	bool sits = swing > 1.5;
	float down = clamp(-swing, 0.0, 1.0);
	float make = 0.0;
	float fling = 0.0;
	if (down > 0.0) {
		make = floor(stride);
		fling = fract(stride) * down;
		stride = 0.0;
	}
	float moving = step(0.001, abs(stride));
	float walk = sin(stride);
	float draw = smoothstep(0.05, 0.55, swing);
	float hit = smoothstep(0.58, 0.7, swing);
	float recover = 1.0 - smoothstep(0.76, 1.0, swing);
	float ready = (draw - hit) * recover;
	float reach = hit * recover;
	float lean = 0.13 * moving - 0.11 * ready + 0.29 * reach;
	float twist = 0.21 * walk - 0.38 * ready + 0.34 * reach;
	if (rank == 2) twist *= 0.25;
	if (rank == 1) twist = -0.63 * draw * recover;

	// Lay out the rows before any joint rotates. A short overlap shadows each plate.
	plate_uv = vec2(VERTEX.x + abs(VERTEX.z) * 0.18, VERTEX.y) * vec2(14.0, 12.0);
	if (part >= 3 && part <= 5) {
		float stride_side = walk * side;
		float knee = 0.34 + 0.48 * max(0.0, -cos(stride) * side) * moving + 0.18 * reach;
		float thigh = -0.20 - side * (0.16 * (1.0 - moving) + 0.18 * reach) - 0.56 * stride_side;
		thigh -= 0.15 * moving * max(0.0, -cos(stride) * side);
		if (sits) {
			thigh = -1.53;
			knee = 0.09;
		}
		// Lying: one leg folded out to the side, the other trailing. Never both straight.
		bool folded = chance(make, 30.0) * side > 0.0;
		float drawn = folded ? 0.3 + 0.2 * chance(make, side + 2.0) : 0.08;
		thigh = mix(thigh, -drawn - fling * (0.5 + 0.8 * chance(make, side + 5.0)), down);
		knee = mix(knee, 2.0 * drawn + fling * 1.1, down);
		float out_by = folded ? 0.85 + 0.3 * chance(make, side + 8.0) : 0.3 + 0.2 * chance(make, side + 8.0);
		float back_by = folded ? 1.35 + 0.35 * chance(make, side + 9.0) : 0.35 + 0.35 * chance(make, side + 9.0);
		mat3 apart = roll(side * down * (out_by - back_by));
		mat3 hip = roll(side * down * out_by) * pitch(thigh);
		mat3 shin = apart * pitch(thigh + knee);
		vec3 hip_at = vec3(side * 0.1 * down, 0.0, 0.0);
		VERTEX -= hip_at;
		vec3 knee_at = vec3(0.0, 0.84, 0.0) + hip_at + hip * vec3(0.0, -0.38, 0.0);
		if (part == 3) {
			VERTEX = knee_at + hip * (VERTEX - vec3(0.0, 0.46, 0.0));
			NORMAL = hip * NORMAL;
		} else if (part == 4) {
			VERTEX = knee_at + shin * (VERTEX - vec3(0.0, 0.46, 0.0));
			NORMAL = shin * NORMAL;
		} else {
			mat3 foot = apart * pitch(sits ? -1.2 : max(0.0, -stride_side) * 0.63);
			VERTEX = knee_at + shin * vec3(0.0, -0.37, 0.0) + foot * (VERTEX - vec3(0.0, 0.09, 0.0));
			NORMAL = foot * NORMAL;
		}
	} else if (part == 2) {
		// Catch the coat on the advancing thigh, leaving the belt in place.
		float hem = clamp((0.92 - VERTEX.y) * 3.1, 0.0, 1.0);
		float across = clamp(VERTEX.x * 6.0, -1.0, 1.0);
		vec3 belt = vec3(0.0, 0.96, 0.0);
		mat3 drape = pitch(lean * (1.0 - hem)) * yaw(twist * (1.0 - hem));
		VERTEX = belt + drape * (VERTEX - belt);
		NORMAL = drape * NORMAL;
		VERTEX.x *= 1.0 + (0.12 + 0.3 * down) * hem;
		VERTEX.x += down * hem * 0.1 * sign(chance(make, 30.0));
		VERTEX.z *= 1.0 + hem * (0.15 + 0.16 * moving);
		VERTEX.z += hem * (0.177 * walk * across + 0.055 + 0.044 * across * (1.0 - moving + reach));
		VERTEX.y += hem * (sits ? 0.25 : 0.086 * abs(walk) + 0.042 * reach);
	} else {
		if (part >= 6 && part <= 12 && part != 11) {
			bool right = side < 0.0;
			float shoulder = right ? 0.14 - walk * 0.35 : -0.12 + walk * 0.58;
			float forearm = right ? -1.18 - walk * 0.23 : -0.83 + walk * 0.47;
			float grip = 0.0;
			if (rank == 1) {
				shoulder = mix(shoulder, right ? 0.22 : -1.49, draw * recover);
				forearm = mix(forearm, right ? -1.97 : -1.59, draw * recover);
			} else if (rank == 2 && !right) {
				shoulder = -0.38;
				forearm = -1.41;
			} else if (rank == 3) {
				shoulder = -0.55 - side * sin(swing * 6.98) * 0.8;
				forearm = shoulder - 1.17;
				grip = forearm + 1.1;
			} else if (right) {
				shoulder += 0.93 * ready - 1.57 * reach;
				forearm -= 0.52 * ready + 0.47 * reach;
				grip = -0.52 - 0.12 * walk + 0.39 * ready + 0.46 * reach;
			} else {
				shoulder += -0.88 * ready + 0.84 * reach;
				forearm += -0.73 * ready + 0.63 * reach;
			}
			// Let the arms drop and lay the spear alongside the body.
			shoulder = mix(shoulder, 0.05 + fling * 1.4 * chance(make, side + 11.0), down);
			forearm = mix(forearm, -0.1 - fling * 1.2, down);
			if (part == 9 || part == 10) grip = mix(grip, -1.57, down);
			// Thrown wide, each arm its own way, the forearm bent at the elbow.
			bool holds = rank == 2 && !right;
			bool above = chance(make, 31.0) * side > 0.0;
			float wide = holds ? 0.0 : side * down * ((above ? 2.1 : 0.95) + 0.4 * chance(make, side + 14.0) + 0.3 * fling);
			float crook = 0.9 + 0.5 * chance(make, side + 17.0);
			float bent = holds ? 0.0 : wide + side * down * (chance(make, side + 18.0) > 0.0 ? crook : -crook);
			vec3 joint = vec3(side * 0.22 * down, 0.0, 0.0);
			VERTEX -= joint;
			vec3 elbow = vec3(0.0, 1.32, 0.0) + joint + roll(wide) * pitch(shoulder) * vec3(0.0, -0.25, 0.0);
			mat3 bend = part == 6 ? roll(wide) * pitch(shoulder) : roll(bent) * pitch(forearm);
			if (part >= 8) {
				vec3 fist = vec3(0.0, 0.8, 0.0);
				vec3 hand_at = elbow + bend * vec3(0.0, -0.27, 0.0);
				bend = roll(bent) * pitch(part == 8 ? forearm : grip - lean);
				if (part == 9) bend = yaw(-twist + 0.15 * reach) * bend;
				VERTEX = hand_at + bend * (VERTEX - fist);
			} else {
				VERTEX = elbow + bend * (VERTEX - vec3(0.0, 1.07, 0.0));
			}
			NORMAL = bend * NORMAL;
		}
		if (part == 13) VERTEX.x -= VERTEX.z * (0.38 * walk + 0.3 * ready);
		if (part == 1 || part == 13) {
			vec3 neck = vec3(0.0, 1.43, 0.0);
			mat3 look = yaw(-0.8 * twist + down * 0.9 * chance(make, 20.0)) * roll(down * 0.35 * chance(make, 21.0)) * pitch(-0.6 * lean);
			VERTEX = neck + look * (VERTEX - neck);
			NORMAL = look * NORMAL;
		}
		vec3 waist = vec3(0.0, 0.96, 0.0);
		mat3 spine = roll(down * 0.38 * chance(make, 23.0)) * pitch(lean - fling * 0.5) * yaw(twist + down * 0.4 * chance(make, 24.0));
		VERTEX = waist + spine * (VERTEX - waist);
		NORMAL = spine * NORMAL;
	}
	VERTEX.y -= sits ? 0.71 : 0.022 + 0.035 * reach + moving * (0.068 * walk * walk - 0.021);
	struck = vec3(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w - 4.0 * float(band), 0.0);
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (COLOR.r > 0.95 && COLOR.g < 0.05) base = worn_cloth;
	else if (COLOR.g > 0.95 && COLOR.r < 0.05) base = worn_trim;
	else if (COLOR.b > 0.95 && COLOR.r < 0.05) {
		vec2 cell = fract(plate_uv);
		vec2 width = max(fwidth(plate_uv), vec2(0.005));
		vec2 groove = 1.0 - smoothstep(vec2(0.015), vec2(0.07) + width, min(cell, 1.0 - cell));
		float seam = max(groove.x, groove.y) * (1.0 - smoothstep(0.12, 0.45, max(width.x, width.y)));
		float rivet = 1.0 - smoothstep(0.025, 0.08 + width.x * 0.4, length(cell - vec2(0.5, 0.78)));
		base = mix(vec3(0.32, 0.34, 0.41), worn_cloth, 0.14) * (0.92 + 0.15 * cell.y - 0.27 * seam);
		base += vec3(0.23, 0.19, 0.14) * rivet * (1.0 - smoothstep(0.06, 0.2, width.x));
	}
	float cold = max(struck.y, 0.0);
	float driven = max(-struck.y, 0.0);
	base = mix(base, vec3(0.55, 0.82, 1.0), cold * 0.75);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = in_lamplight(base, lit_here);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	EMISSION = vec3(struck.x * 0.9) + vec3(0.9, 0.85, 0.75) * edge * 0.18 * lit_here + vec3(0.1, 0.2, 0.3) * cold + vec3(1.0, 0.5, 0.1) * driven * (0.08 + edge * 0.9);
}

void light() {
	float lit = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float band = smoothstep(0.4, 0.56, lit) * (0.18 + 0.82 * lit);
	DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR / PI;
}
