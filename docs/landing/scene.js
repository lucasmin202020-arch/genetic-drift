// DriftSim landing page: the moving blobs.
//
// Every blob was rendered in Blender three times, once per color, plus once
// without eyes (for blinking). This file stacks those pictures over the empty
// dish and bends them a little each frame. No 3D happens in the browser.
//
// The color changes are real genetic drift: a random blob is replaced by a
// copy of a random other blob, so each color's chance of winning is exactly
// the share it has right now. Nothing here favors a color.

(function () {
	'use strict';

	const NAMES = ['Red', 'Green', 'Blue'];
	const STEP_MS = 1150;        // time between color changes
	const FLOW_MS = 1000;        // time one color takes to flow through a blob
	const REST_MS = 6500;        // pause once a color has taken over

	const VERT = `#version 300 es
	in vec2 pos; void main() { gl_Position = vec4(pos, 0.0, 1.0); }`;

	const FRAG = `#version 300 es
	precision highp float;
	precision highp int;
	const int N = COUNT;
	uniform vec2 uView, uOrigin, uSize, uAtlas, uLids;
	uniform float uScale, uLod;
	uniform sampler2D tDish, tR, tG, tB, tMask, tLids;
	uniform vec4 uBox[N];      // blob picture on the page: x0 y0 x1 y1
	uniform vec4 uAt[N];       // place in the atlas: x y, blob middle x, blob base y
	uniform vec4 uPose[N];     // width, height, lean, wobble
	uniform vec4 uTint[N];     // color from, color to, progress, eyelid openness
	uniform vec4 uEye[N];      // first eye: x y radius, body height
	uniform vec4 uEye2[N];     // second eye: x y radius (0 = none), wobble phase
	uniform vec2 uLook[N];
	uniform vec4 uLid[N];      // eyelid picture on the page: x0 y0, atlas place for red
	uniform vec4 uLidAt[N];    // atlas place for green and blue
	out vec4 outColor;

	vec3 dish(vec2 p) { return textureLod(tDish, clamp(p, vec2(1.0), uSize - 1.0) / uSize, uLod).rgb; }

	vec3 body(float c, vec2 uv) {
		if (c < 0.5) return textureLod(tR, uv, uLod).rgb;
		if (c < 1.5) return textureLod(tG, uv, uLod).rgb;
		return textureLod(tB, uv, uLod).rgb;
	}

	vec3 lidColor(int i, float c, vec2 q) {
		vec2 at = c < 0.5 ? uLid[i].zw : (c < 1.5 ? uLidAt[i].xy : uLidAt[i].zw);
		return textureLod(tLids, (q - uLid[i].xy + at) / uLids, uLod).rgb;
	}

	// The iris follows the pointer: shift the picture inside the eye, less near its rim.
	vec2 aim(vec2 q, vec4 eye, vec2 look) {
		if (eye.z <= 0.0) return q;
		float l = length((q - eye.xy) / eye.z);
		return q - look * eye.z * 0.30 * (1.0 - smoothstep(0.30, 0.94, l));
	}

	void main() {
		vec2 p = (vec2(gl_FragCoord.x, uView.y - gl_FragCoord.y) - uOrigin) / uScale;
		vec3 col = dish(p);
		for (int i = 0; i < N; i++) {
			vec4 b = uBox[i];
			if (p.x <= b.x || p.y <= b.y || p.x >= b.z || p.y >= b.w) continue;

			// bend: strongest on the body, fading to nothing at the picture's edge
			vec2 rim = min(p - b.xy, b.zw - p);
			if (b.x <= 0.5) rim.x = min(b.z - p.x, 1e4);
			if (b.z >= uSize.x - 0.5) rim.x = p.x - b.x;
			if (b.w >= uSize.y - 0.5) rim.y = p.y - b.y;
			float h = uEye[i].w;
			float keep = smoothstep(0.0, h * 0.16, min(rim.x, rim.y));
			vec2 base = uAt[i].zw;
			float up = base.y - p.y;
			vec4 pose = uPose[i];
			vec2 q;
			q.y = base.y - up / mix(1.0, up > 0.0 ? pose.y : 1.0, keep);   // reflections keep their height
			q.x = base.x + (p.x - base.x - pose.z * up * keep) / mix(1.0, pose.x, keep);
			q.x += pose.w * keep * h * 0.05 * sin(up / h * 5.0 + uEye2[i].w);
			// a squashed blob can ask for picture that isn't there: fade out before the edge,
			// or the last row of pixels smears into streaks
			vec2 room = min(q - b.xy, b.zw - q);
			if (b.x <= 0.5) room.x = b.z - q.x;
			if (b.z >= uSize.x - 0.5) room.x = q.x - b.x;
			if (b.w >= uSize.y - 0.5) room.y = q.y - b.y;
			float inside = smoothstep(1.0, h * 0.10, min(room.x, room.y));
			q = clamp(q, b.xy + 1.0, b.zw - 1.0);

			float solid = textureLod(tMask, (q - b.xy + uAt[i].xy) / uAtlas, uLod).r;

			// blink: squash the eye into a line and show bare jelly around it
			vec4 tint = uTint[i];
			vec4 eye = uEye[i];
			if (uEye2[i].z > 0.0 && distance(q, uEye2[i].xy) < distance(q, eye.xy)) eye = vec4(uEye2[i].xyz, eye.w);
			vec2 v = (q - eye.xy) / eye.z;
			float open = tint.w;
			vec2 s = q;
			float lid = 0.0;
			if (open < 0.99 && length(v) < 1.28) {
				vec2 sq = vec2(v.x, v.y / max(open, 0.07));
				lid = smoothstep(1.02, 1.12, length(sq)) * (1.0 - smoothstep(1.14, 1.26, length(v)));
				s = mix(q, eye.xy + sq * eye.z, step(length(sq), 1.12));
			}
			s = aim(s, eye, uLook[i]);

			// new color rises through the jelly from the bottom
			float level = (base.y + h * 0.95 - q.y) / (h * 1.95);
			float edge = tint.z * 1.5 - 0.25 + 0.05 * sin(q.x / h * 9.0 + tint.z * 7.0);
			float k = tint.z <= 0.0 ? 0.0 : (tint.z >= 1.0 ? 1.0 : 1.0 - smoothstep(edge - 0.16, edge + 0.10, level));
			vec2 uv = (s - b.xy + uAt[i].xy) / uAtlas;
			vec3 c = k < 0.999 ? body(tint.x, uv) : vec3(0.0);
			if (k > 0.001) c = mix(c, body(tint.y, uv), k);
			if (lid > 0.001) c = mix(c, mix(lidColor(i, tint.x, q), lidColor(i, tint.y, q), k), lid);

			// off the body, add only what the blob changes: its shadow, glow and reflection
			// (that is all low down; higher up, only picture noise is left to add)
			float low = 1.0 - smoothstep(h * 0.25, h * 0.55, base.y - q.y);
			vec3 spill = clamp(col + (c - dish(q)) * keep * inside * low, 0.0, 1.0);
			col = mix(spill, c, solid);
		}
		outColor = vec4(col, 1.0);
	}`;

	// fetch + blob keeps the picture readable by WebGL wherever the page is embedded
	async function loadImage(url) {
		const res = await fetch(url);
		if (!res.ok) throw new Error('Could not load ' + url);
		const local = URL.createObjectURL(await res.blob());
		const im = new Image();
		im.src = local;
		try { await im.decode(); } finally { URL.revokeObjectURL(local); }
		return im;
	}

	function compile(gl, type, src) {
		const s = gl.createShader(type);
		gl.shaderSource(s, src);
		gl.compileShader(s);
		if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s));
		return s;
	}

	const rand = (a, b) => a + Math.random() * (b - a);
	const pick = (list) => list[Math.floor(Math.random() * list.length)];

	async function start(options) {
		const canvas = options.canvas;
		const root = options.path;
		const gl = canvas.getContext('webgl2', { alpha: false, antialias: false, powerPreference: 'low-power' });
		if (!gl || gl.getParameter(gl.MAX_TEXTURE_SIZE) < 4096) return null;

		const scene = await (await fetch(root + 'scene.json')).json();
		const files = ['dish', 'blobs-r', 'blobs-g', 'blobs-b', 'mask', 'lids'];
		const images = await Promise.all(files.map((f) => loadImage(root + f + '.webp')));

		const n = scene.blobs.length;
		const prog = gl.createProgram();
		gl.attachShader(prog, compile(gl, gl.VERTEX_SHADER, VERT));
		gl.attachShader(prog, compile(gl, gl.FRAGMENT_SHADER, FRAG.replace('COUNT', n)));
		gl.linkProgram(prog);
		if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(prog));
		gl.useProgram(prog);
		gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
		gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
		const loc = gl.getAttribLocation(prog, 'pos');
		gl.enableVertexAttribArray(loc);
		gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
		const U = (name) => gl.getUniformLocation(prog, name);

		['tDish', 'tR', 'tG', 'tB', 'tMask', 'tLids'].forEach((name, i) => {
			gl.activeTexture(gl.TEXTURE0 + i);
			gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
			gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);
			gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB8, gl.RGB, gl.UNSIGNED_BYTE, images[i]);
			gl.generateMipmap(gl.TEXTURE_2D);
			gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
			gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
			gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAX_LEVEL, 2);
			gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
			gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
			gl.uniform1i(U(name), i);
		});

		gl.uniform2f(U('uSize'), scene.w, scene.h);
		gl.uniform2f(U('uAtlas'), scene.atlas[0], scene.atlas[1]);
		gl.uniform2f(U('uLids'), scene.lids[0], scene.lids[1]);
		const flat = (fn) => new Float32Array(scene.blobs.flatMap(fn));
		gl.uniform4fv(U('uBox'), flat((b) => b.box));
		gl.uniform4fv(U('uAt'), flat((b) => [b.at[0], b.at[1], (b.body[0] + b.body[2]) / 2, b.body[3] - (b.body[3] - b.body[1]) * 0.08]));
		gl.uniform4fv(U('uEye'), flat((b) => [...b.eyes[0], b.body[3] - b.body[1]]));
		gl.uniform4fv(U('uEye2'), flat((b, i) => [...(b.eyes[1] || [0, 0, 0]), i * 1.7]));
		gl.uniform4fv(U('uLid'), flat((b) => [b.lid[0], b.lid[1], ...b.lidAt[0]]));
		gl.uniform4fv(U('uLidAt'), flat((b) => [...b.lidAt[1], ...b.lidAt[2]]));
		const uPose = U('uPose'), uTint = U('uTint'), uLook = U('uLook');
		const uView = U('uView'), uOrigin = U('uOrigin'), uScale = U('uScale'), uLod = U('uLod');

		const first = options.colors && options.colors.length === n ? options.colors : scene.blobs.map((b) => b.color);
		const blobs = scene.blobs.map((b, i) => ({
			data: b,
			from: first[i], to: first[i], flow: 1,
			squash: 0, squashV: 0, lean: 0, leanV: 0, wobble: 0,
			phase: rand(0, 6.28), pace: rand(0.8, 1.15),
			look: [0, 0], goal: [0, 0], glanceAt: 0,
			lid: 1, blinkAt: rand(800, 5000), blinkT: -1,
		}));
		const pose = new Float32Array(n * 4), tint = new Float32Array(n * 4), look = new Float32Array(n * 2);

		// --- fitting the picture to the screen (same sums as the CSS for .still) ---
		let quality = 1, ox = 0, oy = 0, scale = 1, dpr = 1;
		function resize() {
			const w = canvas.clientWidth, h = canvas.clientHeight;
			if (!w || !h) return;
			dpr = Math.min(window.devicePixelRatio || 1, 2) * quality;
			dpr = Math.min(dpr, Math.sqrt(2600000 / (w * h)));
			canvas.width = Math.round(w * dpr);
			canvas.height = Math.round(h * dpr);
			const tall = w / h < 1;
			scale = Math.max(w / scene.w, (tall ? 0.64 : 1) * h / scene.h);
			ox = (w - scene.w * scale) / 2;
			oy = h - scene.h * scale;
			gl.viewport(0, 0, canvas.width, canvas.height);
			gl.uniform2f(uView, canvas.width, canvas.height);
			gl.uniform2f(uOrigin, ox * dpr, oy * dpr);
			gl.uniform1f(uScale, scale * dpr);
			gl.uniform1f(uLod, Math.max(0, Math.log2(1 / (scale * dpr)) - 0.25));
		}
		new ResizeObserver(resize).observe(canvas);
		resize();

		// --- pointer: eyes follow it, blobs react to it ---
		let pointer = null, pointerAt = -1e9, hovered = null;
		const toPicture = (e) => {
			const r = canvas.getBoundingClientRect();
			return [(e.clientX - r.left - ox) / scale, (e.clientY - r.top - oy) / scale];
		};
		function blobAt(p) {
			for (let i = n - 1; i >= 0; i--) {
				const [x0, y0, x1, y1] = blobs[i].data.body;
				const dx = (p[0] - (x0 + x1) / 2) / ((x1 - x0) / 2), dy = (p[1] - y1) / (y1 - y0);
				if (dy <= 0.02 && dx * dx + dy * dy < 1) return blobs[i];
			}
			return null;
		}
		window.addEventListener('pointermove', (e) => {
			pointer = toPicture(e);
			pointerAt = performance.now();
			const over = e.target === canvas ? blobAt(pointer) : null;
			if (over && over !== hovered) { over.squashV -= 1.1; over.leanV += rand(-0.5, 0.5); }
			hovered = over;
			canvas.style.cursor = over ? 'pointer' : '';
		}, { passive: true });
		canvas.addEventListener('pointerdown', (e) => {
			pointer = toPicture(e);
			pointerAt = performance.now();
			const b = blobAt(pointer);
			if (b) { b.squashV -= 4.2; b.leanV += rand(-1.2, 1.2); b.wobble = 1; b.blinkT = 0; }
		});

		// --- drift ---
		let nextStep = performance.now() + 2600, over = false;
		function driftStep(now) {
			if (over) {
				over = false;
				// everyone goes back to an even three-way split, in a random order
				const deal = blobs.map((_, i) => i % 3);
				for (let i = n - 1; i > 0; i--) {
					const j = Math.floor(Math.random() * (i + 1));
					[deal[i], deal[j]] = [deal[j], deal[i]];
				}
				blobs.forEach((b, i) => recolor(b, deal[i]));
				options.onStart && options.onStart();
				nextStep = now + 2600;
				return;
			}
			// one death and one birth; pairs that match would change nothing, so skip those
			let dead, parent;
			do { dead = pick(blobs); parent = pick(blobs); } while (dead.to === parent.to);
			recolor(dead, parent.to);
			nextStep = now + STEP_MS;
			if (blobs.every((b) => b.to === blobs[0].to)) {
				over = true;
				nextStep = now + REST_MS;
				options.onWin && setTimeout(() => options.onWin(NAMES[blobs[0].to]), FLOW_MS * 0.8);
			}
		}
		function recolor(b, color) {
			if (b.to === color) return;
			b.from = b.to; b.to = color; b.flow = 0;
			b.squashV -= 1.7; b.wobble = Math.max(b.wobble, 0.6); b.blinkT = 0;
		}

		// --- graduation caps: they drop onto every blob when a teacher comes by ---
		// The teacher page asks for { worn: true }: there the caps are already on.
		const CAP = { rim: 0.90, middle: 0.46 };       // where the head sits inside the picture
		const caps = [];
		async function graduate(how) {
			const worn = !!(how && how.worn);
			if (caps.length) return;
			const im = new Image();
			im.src = root + 'cap.webp';
			await im.decode();
			if (caps.length) return;                   // clicked twice
			const holder = document.createElement('div');
			holder.style.cssText = 'position:absolute;inset:0;overflow:hidden;pointer-events:none';
			canvas.after(holder);
			blobs.forEach((b, i) => {
				const el = new Image();
				el.src = im.src;
				const [x0, , x1] = b.data.body;
				const wide = (x1 - x0) * 0.50;
				el.alt = '';
				el.style.cssText = 'position:absolute;left:0;top:0;transform-origin:46% 90%;visibility:hidden';
				holder.append(el);
				caps.push({ el, b, i, wide, tall: wide * im.naturalHeight / im.naturalWidth,
					wait: worn ? 0 : 0.05 + 0.05 * i + rand(0, 0.08), up: worn ? 0 : 760, fall: 0, landed: 0,
					tilt: i * 47 % 19 - 9, spin: rand(-70, 70) });   // same tilt on both pages and in still-caps.webp
			});
			holder.id = 'caps';
			if (worn) moveCaps(0);
		}
		function ungraduate() {
			const holder = document.getElementById('caps');
			if (holder) holder.remove();
			caps.length = 0;
		}
		function moveCaps(dt) {
			for (const c of caps) {
				if ((c.wait -= dt) > 0) continue;
				if (c.up > 0 || c.fall) {
					c.fall += 4200 * dt;
					c.up -= c.fall * dt;
					if (c.up <= 0) {
						c.up = 0;
						if (!c.landed) { c.b.squashV -= 3.4; c.b.leanV += rand(-0.6, 0.6); c.b.wobble = 0.8; c.b.blinkT = 0; }
						c.landed++;
						c.fall = c.landed < 3 ? -c.fall * 0.24 : 0;
						c.spin *= 0.2;
					}
				}
				const [x0, y0, x1, y1] = c.b.data.body, h = y1 - y0;
				const base = y1 - h * 0.08, tall = h * 0.80 * pose[c.i * 4 + 1], lean = pose[c.i * 4 + 2];
				const x = ox + ((x0 + x1) / 2 + lean * tall) * scale;
				const y = oy + (base - tall - c.up) * scale;
				const w = c.wide * scale;
				c.el.style.visibility = 'visible';
				c.el.style.width = w + 'px';
				c.el.style.transform = `translate(${x - w * CAP.middle}px, ${y - c.tall * scale * CAP.rim}px) rotate(${c.tilt + lean * 50 + c.spin * c.up / 760}deg)`;
			}
		}

		function step(now, dt) {
			if (now >= nextStep) driftStep(now);
			const watching = pointer && now - pointerAt < 3500;
			blobs.forEach((b, i) => {
				// springs
				b.squashV += (-90 * b.squash - 7 * b.squashV) * dt;
				b.squash += b.squashV * dt;
				b.leanV += (-70 * b.lean - 6 * b.leanV) * dt;
				b.lean += b.leanV * dt;
				b.wobble *= Math.exp(-2.6 * dt);
				if (b.flow < 1) b.flow = Math.min(1, b.flow + dt * 1000 / FLOW_MS);
				const breath = Math.sin(now * 0.0017 * b.pace + b.phase);
				const tall = 1 + 0.020 * breath + b.squash;
				pose[i * 4] = 1 - 0.012 * breath - b.squash * 0.7;
				pose[i * 4 + 1] = Math.max(0.7, Math.min(1.25, tall));
				pose[i * 4 + 2] = b.lean + 0.022 * Math.sin(now * 0.0009 * b.pace + b.phase * 2);
				pose[i * 4 + 3] = b.wobble * Math.sin(now * 0.02);

				// eyes
				const eye = b.data.eyes[0];
				if (watching) {
					const dx = pointer[0] - eye[0], dy = pointer[1] - eye[1], d = Math.hypot(dx, dy) || 1;
					const reach = Math.min(1, d / (eye[2] * 3.5));
					b.goal = [dx / d * reach, dy / d * reach];
					b.glanceAt = now + rand(300, 1500);
				} else if (now > b.glanceAt) {
					b.goal = Math.random() < 0.4 ? [0, 0] : [rand(-0.85, 0.85), rand(-0.45, 0.5)];
					b.glanceAt = now + rand(1200, 4200);
				}
				const ease = 1 - Math.exp(-11 * dt);
				b.look[0] += (b.goal[0] - b.look[0]) * ease;
				b.look[1] += (b.goal[1] - b.look[1]) * ease;
				look[i * 2] = b.look[0];
				look[i * 2 + 1] = b.look[1];

				// blinking
				if (b.blinkT < 0 && now > b.blinkAt) b.blinkT = 0;
				if (b.blinkT >= 0) {
					b.blinkT += dt * 1000;
					const x = b.blinkT / 210;
					b.lid = x >= 1 ? 1 : 1 - Math.pow(Math.sin(Math.PI * x), 0.7);
					if (x >= 1) { b.blinkT = -1; b.blinkAt = now + rand(2200, 7000); }
				}
				tint[i * 4] = b.from;
				tint[i * 4 + 1] = b.to;
				tint[i * 4 + 2] = b.flow;
				tint[i * 4 + 3] = b.lid;
			});
			moveCaps(dt);
		}

		function draw() {
			gl.uniform4fv(uPose, pose);
			gl.uniform4fv(uTint, tint);
			gl.uniform2fv(uLook, look);
			gl.drawArrays(gl.TRIANGLES, 0, 3);
		}

		let running = false, last = 0, slow = 0, frames = 0;
		function frame(now) {
			if (!running) return;
			const gap = Math.max(0, now - last);   // the first frame's clock can lag behind
			last = now;
			step(now, Math.min(gap, 50) / 1000);
			draw();
			// weak graphics chip: draw fewer pixels instead of stuttering
			if (gap < 400) { slow += gap; frames++; }
			if (frames === 50) {
				if (slow / frames > 26 && quality > 0.5) { quality *= 0.8; resize(); }
				slow = frames = 0;
			}
			requestAnimationFrame(frame);
		}
		let wanted = true;
		function sync() {
			const go = wanted && !document.hidden;
			if (go && !running) {
				running = true;
				last = performance.now();
				nextStep = Math.max(nextStep, last + 900);
				requestAnimationFrame(frame);
			} else if (!go) {
				running = false;
			}
		}
		document.addEventListener('visibilitychange', sync);
		canvas.addEventListener('webglcontextlost', () => { wanted = false; sync(); canvas.classList.remove('on'); });

		step(performance.now(), 0);
		draw();
		sync();
		canvas.classList.add('on');
		return {
			pause() { wanted = false; sync(); },
			resume() { wanted = true; sync(); },
			graduate, ungraduate,
			blobs, step, draw,
		};
	}

	window.DriftScene = { start };
}());
