// SPDX-License-Identifier: Apache-2.0
// A tumbling ginkgo fan or a notched flower petal. Rotation, edge-on
// foreshortening and the colour of the reverse face follow the same roll.
vec3 flutter(vec3 base, vec2 p, float spacing, vec2 travel, float seed,
             float size, bool autumn, float opacity) {
    vec3 r;
    vec2 d = drift(p, spacing, travel, seed, r);
    if (max(abs(d.x),abs(d.y)) < size*2.3) {
        float spin = TAU*(r.y + phase*(4.0+floor(5.0*r.z)));
        float yaw = 0.98*sin(spin + r.x*4.0) + r.x*TAU + TAU*phase*2.0;
        float flip = cos(spin*2.0 + r.z*5.0);
        vec2 q = mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw))) * d;
        float radius = size*(0.66+0.49*r.y);
        q /= radius;
        q.x /= 0.24 + 0.76*abs(flip);
        float aa = 0.8/radius;
        float coverage;
        vec3 tint;
        if (autumn) {
            q.y += 0.42;
            float dist = length(q);
            float edge = dist - 1.24 + 0.16*exp2(-75.0*q.x*q.x) + 0.042*sin(17.0*q.x);
            float fan = max(edge, abs(q.x)*0.70-q.y-0.24*q.x*q.x);
            float stem = max(abs(q.x+q.y*q.y*0.21)-0.055,abs(q.y+0.33)-0.39);
            coverage = 1.0-smoothstep(-aa,aa,min(fan,stem));
            tint = mix(vec3(0.86,0.35,0.095),vec3(1.0,0.88,0.37),
                clamp(0.18 + 0.42*dist + 0.25*flip + 0.17*sin(q.x*5.0+r.z),0.0,1.0));
        } else {
            float notch = 0.25*exp2(-65.0*q.x*q.x)*max(0.0,-q.y);
            float edge = length(vec2(q.x*(1.42+0.36*q.y),q.y))+notch;
            coverage = 1.0-smoothstep(1.0-aa,1.0+aa,edge);
            tint = mix(vec3(1.0,0.56,0.74),vec3(1.0,0.97,0.93),clamp(0.52+flip*0.38-q.y*0.34,0.0,1.0));
        }
        return mix(base,tint,opacity*coverage);
    }
    return base;
}

// The original paintings include a handful of airborne petals. Sample
// the continuation of the surface behind them as they leave their marks.
vec3 underLeaf(sampler2D art, vec3 c, vec2 p, vec2 center, vec2 radius, vec2 stepPx) {
    vec2 d = (p-center)/radius;
    float mask = 1.0-smoothstep(0.70,1.0,dot(d,d));
    if (mask > 0.0) {
        vec3 back = texture(art,(p+stepPx)/CANVAS).rgb;
        return mix(c,back,mask);
    }
    return c;
}
