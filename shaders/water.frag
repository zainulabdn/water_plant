#version 460 core
#include <flutter/runtime_effect.glsl>

// The pool of water: rolling surface, depth gradient, moving light
// (caustics) and ripples that spread from wherever a finger touched.

uniform vec2 uSize;
uniform float uTime;
uniform float uTop;    // y of the resting surface, in px
uniform float uSlope;  // surface lean from tilting the phone
uniform float uNight;  // 0 day .. 1 night
uniform float uLook;   // 0 sky, 1 neon, 2 paper
uniform float uSlosh;  // extra wave height while the level is moving
uniform vec3 uR0;      // ripples: x, y, age in seconds (age < 0 = unused)
uniform vec3 uR1;
uniform vec3 uR2;
uniform vec3 uR3;

out vec4 fragColor;

float ripple(vec2 p, vec3 r) {
  if (r.z < 0.0) return 0.0;
  float d = distance(p, r.xy);
  float front = r.z * 260.0;
  float ring = sin((d - front) * 0.11);
  float near = exp(-abs(d - front) * 0.018);
  return ring * near * exp(-r.z * 1.5);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float x = p.x / uSize.x;
  float t = uTime;

  float rip = ripple(p, uR0) + ripple(p, uR1) + ripple(p, uR2) + ripple(p, uR3);

  float lean = -uSlope * (p.x - uSize.x * 0.5);
  float amp = 5.0 + uSlosh;
  float front = uTop + lean
      + amp * sin(x * 6.2832 * 1.6 - t * 1.05)
      + amp * 0.4 * sin(x * 6.2832 * 3.7 + t * 1.7)
      + rip * 7.0;
  float back = uTop - 5.0 + lean
      + (amp + 1.0) * sin(x * 6.2832 * 1.2 + t * 0.52 + 1.7)
      + (amp + 1.0) * 0.4 * sin(x * 6.2832 * 2.8 - t * 0.9);

  vec3 shallow = vec3(0.47, 0.74, 0.98);
  vec3 deep = vec3(0.16, 0.46, 0.84);
  vec3 mist = vec3(0.61, 0.80, 0.97);
  if (uLook > 1.5) {
    shallow = vec3(0.66, 0.76, 0.84);
    deep = vec3(0.45, 0.57, 0.70);
    mist = vec3(0.78, 0.84, 0.88);
  } else if (uLook > 0.5) {
    shallow = vec3(0.10, 0.92, 0.98);
    deep = vec3(0.30, 0.10, 0.70);
    mist = vec3(0.95, 0.25, 0.85);
  }
  vec3 dusk = vec3(0.07, 0.14, 0.40);
  shallow = mix(shallow, dusk, uNight * 0.30);
  deep = mix(deep, dusk, uNight * 0.45);

  if (p.y < front) {
    // Above the front wave: only the paler wave behind may show.
    float a = smoothstep(back - 1.0, back + 1.0, p.y) * 0.40;
    fragColor = vec4(mist * a, a);
    return;
  }

  float depth = clamp((p.y - front) / max(uSize.y - uTop, 1.0), 0.0, 1.0);
  vec3 col = mix(shallow, deep, depth);

  // Caustics: a drifting net of light, brightest near the surface.
  vec2 q = p * 0.013 + vec2(rip * 0.6);
  float net = 0.0;
  for (int i = 0; i < 3; i++) {
    float fi = float(i);
    q += 0.7 * vec2(sin(q.y * 1.3 + t * 0.55 + fi * 1.7),
                    cos(q.x * 1.1 - t * 0.45 + fi * 2.3));
    net += abs(sin(q.x * 1.2) * cos(q.y * 1.2));
  }
  float light = pow(clamp(1.0 - net / 3.0, 0.0, 1.0), 3.0);
  float glow = uLook > 1.5 ? 0.10 : 0.42;
  col += light * glow * (1.0 - depth * 0.75);

  // Shafts of light leaning down from the surface.
  float shaft = 0.5 + 0.5 * sin((p.x + (p.y - front) * 0.45) * 0.035 + t * 0.3);
  col += shaft * shaft * 0.07 * (1.0 - depth) * (uLook > 1.5 ? 0.0 : 1.0);

  // Bright line where the surface catches the light, and ripple rings.
  float foam = smoothstep(4.5, 0.0, abs(p.y - front - 2.5));
  col = mix(col, vec3(1.0), foam * 0.6);
  col += abs(rip) * 0.35;

  float alpha = mix(0.62, 0.86, depth);
  alpha = max(alpha, foam * 0.8);
  fragColor = vec4(clamp(col, 0.0, 1.0) * alpha, alpha);
}
