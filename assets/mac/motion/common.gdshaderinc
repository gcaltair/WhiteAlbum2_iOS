// SPDX-License-Identifier: Apache-2.0
// All measurements follow the 1280 x 720 illustration, even on Retina displays.
// One clock for falling particles and the single motion in each illustration.
uniform float phase = 0.0;
const vec2 CANVAS = vec2(1280.0, 720.0);
const vec3 AMBER = vec3(1.0, 0.62, 0.31);

float band(float x, float lo, float hi, float feather) {
    return smoothstep(lo-feather, lo+feather, x) * (1.0-smoothstep(hi-feather, hi+feather, x));
}

float oval(vec2 delta, vec2 radii) {
    vec2 v = delta / radii;
    return exp2(-2.0 * dot(v,v));
}

// Stable per-cell seeds. No random state or texture uploads during playback.
vec3 seed3(vec2 cell) {
    vec3 v = fract(vec3(cell.xyx) * vec3(0.1031,0.1030,0.0973));
    v += dot(v, v.yxz + 33.33);
    return fract((v.xxy+v.yzz)*v.zyx);
}

float softNoise(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    vec2 row = mix(vec2(seed3(cell).x,seed3(cell+vec2(0.0,1.0)).x),
                   vec2(seed3(cell+vec2(1.0,0.0)).x,seed3(cell+vec2(1.0)).x), f.x);
    return mix(row.x,row.y,f.y);
}

// One seed per moving cell. The same cells return at the end of the cycle.
// Keep each sprite inside its cell, including its defocus halo.
vec2 drift(vec2 p, float spacing, vec2 travel, float seed, out vec3 r) {
    float a = TAU*phase;
    vec2 coord = p/spacing - phase*travel + vec2(2.54,8.29)*seed;
    coord.x -= 0.24*sin(a*2.0+seed) + 0.12*sin(p.y*0.012+seed-a*3.0);
    coord.y -= 0.14*cos(a*3.0+seed);
    vec2 id = floor(coord);
    // Wrap once along the trajectory. Use the centre of the cell and
    // quantize before hashing so tiny GPU roundoff cannot change its seed.
    id -= floor((id.y + 0.5) / travel.y) * travel;
    r = seed3(round(id) + seed);
    float roll = r.z*TAU + a * (2.0+floor(r.x*3.0));
    vec2 wind = vec2(sin(roll), cos(roll + r.y*TAU));
    return (fract(coord)-0.5 - 0.51*(r.xy-0.5) - 0.09*wind)*spacing;
}
