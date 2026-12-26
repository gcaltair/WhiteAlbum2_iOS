// SPDX-License-Identifier: Apache-2.0
// Near flakes traverse more of the picture and are increasingly defocused.
// Positive wind moves right. The caller masks the storm behind the glass.
float flurry(vec2 p, float wind, float scale) {
    vec2 q = p / scale;
    vec3 r;
    vec2 d = drift(q, 33.0, vec2(4.0*wind,14.0), 13.0, r);
    float light = (0.25+0.32*r.z)*oval(d,vec2(0.87+0.63*r.x,1.10+0.76*r.x));
    d = drift(q, 55.0, vec2(6.0*wind,18.0), 9.1, r);
    d.x -= wind*d.y*0.32;
    light += (0.38+0.43*r.z)*oval(d,vec2(1.16,1.75)*(0.9+0.92*r.x));
    d = drift(q, 105.0, vec2(7.0*wind,23.0), 32.0, r);
    d.x -= wind*d.y*0.30;
    light += (0.22+0.46*r.z)*oval(d,vec2(2.5,3.5)*(0.7+0.82*r.x));
    d = drift(q, 196.0, vec2(4.0*wind,19.0), 5.3, r);
    return min(light + 0.37*r.z*oval(d,vec2(4.0+5.0*r.y)),1.0);
}
