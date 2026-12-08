#version 460 core
#include <flutter/runtime_effect.glsl>

// Liquid glass for a rounded panel, used as a backdrop filter: whatever is
// behind the panel is softened, bent near the edges like a lens, tinted,
// and given a bright rim.

// Set by the engine.
uniform vec2 u_size;
uniform sampler2D u_texture;

uniform vec2 uScreen;   // screen size in logical px
uniform vec4 uRect;     // panel left, top, right, bottom in logical px
uniform float uRadius;
uniform vec4 uTint;     // rgb + strength
uniform float uTime;

out vec4 fragColor;

vec4 pick(vec2 p) {
  vec2 uv = clamp(p / uScreen, 0.0, 1.0);
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(u_texture, uv);
}

void main() {
  vec2 p = FlutterFragCoord().xy / u_size * uScreen;
  vec2 centre = (uRect.xy + uRect.zw) * 0.5;
  vec2 halfSize = (uRect.zw - uRect.xy) * 0.5;

  // Signed distance to the rounded rectangle: negative inside.
  vec2 q = abs(p - centre) - halfSize + uRadius;
  float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - uRadius;

  // 0 deep inside, 1 right at the rim.
  float edge = smoothstep(-30.0, 0.0, d);
  vec2 toCentre = normalize(centre - p + 0.0001);
  vec2 bent = p + toCentre * edge * edge * 26.0;

  // Soft blur: a ring of taps around the bent point.
  vec4 sum = pick(bent) * 2.0;
  float r = 7.0;
  for (int i = 0; i < 8; i++) {
    float a = float(i) * 0.7854;
    sum += pick(bent + vec2(cos(a), sin(a)) * r);
    sum += pick(bent + vec2(cos(a + 0.39), sin(a + 0.39)) * r * 2.0) * 0.5;
  }
  vec3 col = sum.rgb / 14.0;

  col = mix(col, uTint.rgb, uTint.a);

  // Rim light that slowly travels around the edge, and a sheen on top.
  float around = atan(p.y - centre.y, p.x - centre.x);
  float travel = 0.6 + 0.4 * sin(around * 2.0 - uTime * 0.7);
  float rim = pow(edge, 5.0);
  col += rim * 0.42 * travel;
  float sheen = smoothstep(uRect.y + 46.0, uRect.y, p.y) * 0.10;
  col += sheen;

  fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
