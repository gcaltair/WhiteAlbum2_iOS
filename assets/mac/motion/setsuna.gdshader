// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"

// Taper each wing from the breast to a soft tip, also when banking.
float distant_bird(vec2 delta, float span, float stroke, float tilt) {
    vec2 q = delta / span;
    float u = abs(q.x);
    float mid = tilt * q.x + stroke * u - 0.23 * sin(PI * u);
    float wing = max(abs(q.y - mid) - (0.102 - 0.069 * u * u), u - 1.0);
    float breast = length(q * vec2(0.81, 1.15)) - 0.16;
    float aa = 0.84 / span;
    return 1.0 - smoothstep(-aa, aa, min(wing, breast));
}

void fragment() {
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec2 p = UV * CANVAS;

    // Stop above the highest fence fittings and inside the open doorway.
    float fence = p.y + (p.x - 1280.0) * 0.158;
    float lintel = p.y + (p.x - 492.0) * 0.40;
    float sky = (1.0 - smoothstep(141.0, 170.0, fence))
              * smoothstep(28.0, 52.0, lintel)
              * smoothstep(494.0, 585.0, p.x);
    if (sky > 0.0) {
        // Each bank follows a shallow closed path along the painted cloud streaks.
        float bank = p.y + 0.30 * (p.x - 880.0);
        float lag = 0.0034 * (bank - 110.0);
        float angle = TAU * scene_phase + lag;
        vec2 drift_px = vec2(12.0, -3.2) * (sin(angle) - sin(lag));
        drift_px.y += 0.85 * (cos(lag) - cos(angle));

        // Ease the displacement at the crop. A single sample keeps fine wisps sharp.
        drift_px.x *= 1.0 - smoothstep(1190.0, 1280.0, p.x);
        drift_px.y *= smoothstep(0.0, 30.0, p.y);
        COLOR.rgb = texture(TEXTURE, UV - sky * drift_px / CANVAS).rgb;

        // The birds cross the open sky once. Each wraps outside the frame.
        float a = TAU * accent_phase;
        for (int i = 0; i < 3; i++) {
            float k = float(i);
            float f = fract(accent_phase + 0.305 - 0.053 * k - 0.008 * step(1.5, k));
            float x = 420.0 + 980.0 * f;
            if (abs(p.x - x) < 10.0) {
                float y = 218.0 - 152.0 * f + (i == 1 ? -24.0 : 7.0 * k);
                y += 4.2 * sin(3.0 * a + 0.9 * k) + 2.2 * sin(5.0 * a + 1.7 * k);
                if (abs(p.y - y) < 10.0) {
                    float flap = smoothstep(-0.22, 0.42, sin(8.0 * a + 2.25 * k + 0.65 * sin(3.0 * a + k)));
                    float beat = a * (61.0 + 3.0 * k) + 1.4 * k + 0.55 * sin(4.0 * a + 1.3 * k);
                    float stroke = -0.08 + 0.54 * flap * sin(beat);
                    float span = (7.8 - k) * (1.0 - 0.18 * stroke * stroke);
                    float tilt = -0.05 + 0.14 * sin(4.0 * a + 1.98 * k);
                    float bird = distant_bird(p - vec2(x, y), span, stroke, tilt);
                    float opacity = (0.76 - 0.055 * k) * smoothstep(494.0, 496.0, p.x);
                    COLOR.rgb = mix(COLOR.rgb, vec3(0.165, 0.155, 0.26), bird * opacity);
                }
            }
        }
    }

    // Follow the sloping edge of the sunlit tiles. The painted warmth masks
    // the mesh shadows and the dark joints without moving their texture.
    if (p.x > 826.0 && p.y > 532.0) {
        float depth = p.y - 605.0 - 0.08 * (p.x - 1033.0);
        float across = p.x - 1033.0 + 0.12 * depth;
        float reflection = oval(vec2(across, depth), vec2(108.0, 87.0));
        reflection *= smoothstep(-50.0, -37.0, depth) * smoothstep(826.0, 886.0, p.x);
        float warmth = smoothstep(0.105, 0.48, COLOR.r - COLOR.b)
                     * smoothstep(0.36, 0.62, COLOR.g);

        // A broad crest runs from the fence towards the viewer.
        float t = TAU * detail_phase;
        float glint = 0.82 * sin(2.0 * t - 0.033 * depth - 0.009 * across - 0.56)
                    + 0.18 * sin(3.0 * t - 0.061 * depth + 0.011 * across - 0.60);
        vec3 gold = mix(vec3(0.064, 0.045, 0.023), vec3(0.0, 0.069, 0.043),
                        smoothstep(0.88, 1.0, COLOR.r));
        COLOR.rgb += gold * (reflection * warmth * glint);
    }
}
