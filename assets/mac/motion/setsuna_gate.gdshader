// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"
#include "leaves.gdshaderinc"

// Warm sun against cool stone. The short diagonal filter suppresses stone grain
// and mortar lines in the light mask without moving any of the masonry.
float sunlight(sampler2D art, vec2 p, float pier) {
    vec2 d = vec2(1.05,0.88);
    vec3 sampleColor = (texture(art,(p-d)/CANVAS).rgb +
                      2.0*texture(art,p/CANVAS).rgb +
                          texture(art,(p+d)/CANVAS).rgb)*0.25;
    return smoothstep(mix(-0.19,-0.10,pier),0.17,sampleColor.r-sampleColor.b);
}

float foliage(vec3 color) {
    return smoothstep(0.025,0.135,color.g-color.b)*smoothstep(0.39,0.49,color.g);
}

float openSky(vec3 color) {
    float blue = min(color.b-color.g,color.g-color.r);
    return smoothstep(0.94,0.985,color.b)*smoothstep(-0.024,-0.012,blue);
}

void fragment() {
    vec2 p = UV*CANVAS;
    vec3 c = COLOR.rgb;
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    if (p.x > 430.0) {
        // Stop at the cornices, gate, plinth and flower bed.
        float wall = smoothstep(430.0,453.0,p.x)*(1.0-smoothstep(485.0,494.0,p.x)) *
                     band(p.y,137.0+0.28*(p.x-494.0),624.0-0.10*(p.x-494.0),10.0);
        float post = band(p.x,1124.0,1236.0,4.0) *
                     band(p.y,283.0+0.10*(p.x-1120.0),408.0+0.32*max(1200.0-p.x,0.0),6.0);
        float stone = max(wall,post);
        if (stone > 0.0) {
            float a = TAU*scene_phase;
            float pier = step(1000.0,p.x);
            float breeze = sin(2.0*a-0.56-0.32*pier+0.38*sin(p.y*0.017)) +
                           0.26*sin(3.0*a-0.73+p.y*0.032);
            // Project the same breeze along the receding courses on each face.
            float slope = mix(0.39-0.00078*p.y,0.33-0.00071*p.y,pier);
            float dx = mix(6.5,4.8,pier)*breeze;
            vec2 shift = vec2(dx,slope*dx+1.65*sin(3.0*a-p.y*0.024+0.6*pier));
            float change = sunlight(TEXTURE,p-shift*stone,pier)-sunlight(TEXTURE,p,pier);
            c += stone*change*mix(vec3(0.31,0.21,0.095),vec3(0.21,0.14,0.046),pier);
        }
        // The left crown extends lower than the tips above the school roof.
        float lower = mix(246.0,157.0,smoothstep(758.0,835.0,p.x));
        float tips = smoothstep(536.0,637.0,p.x)*(1.0-smoothstep(980.0,1023.0,p.x-0.56*p.y)) *
                     smoothstep(0.0,54.0,p.y)*(1.0-smoothstep(lower-34.0,lower,p.y));
        if (tips > 0.0) {
            float t = TAU*accent_phase;
            float lag = 0.004*(p.x-750.0)-0.003*(p.y-110.0);
            float sway = 2.05*sin(2.0*t-0.61-lag)+0.52*sin(5.0*t-0.021*p.x+0.016*p.y);
            vec2 bend = tips*vec2(sway,0.31*sway+0.54*sin(3.0*t-1.6*lag));
            vec3 leaf = texture(TEXTURE,UV-bend/CANVAS).rgb;
            // Require foliage at both ends to keep branches and sky gaps still.
            c = mix(c,leaf,min(foliage(c),foliage(leaf)));
        }
        c = underLeaf(TEXTURE,c,p,vec2(589.0,239.0),vec2(17.0,16.0),vec2(21.0,9.0));
        c = underLeaf(TEXTURE,c,p,vec2(845.0,163.0),vec2(9.0,7.0),vec2(-12.0,0.0));
        c = underLeaf(TEXTURE,c,p,vec2(988.0,205.0),vec2(14.0,10.0),vec2(19.0,-6.0));
        // The gap between the two crowns narrows above the roof and tower.
        float canopy = mix(151.0,126.0,smoothstep(872.0,926.0,p.x));
        float roof = mix(223.0,192.0,smoothstep(879.0,898.0,p.x));
        float gap = band(p.x,786.0,965.0,10.0)*band(p.y,canopy,roof,5.0);
        if (gap > 0.0) {
            float turn = TAU*detail_phase;
            float reach = mix(10.6,6.4,smoothstep(157.0,228.0,p.y));
            vec2 q = p + vec2(reach*sin(turn-0.28),1.65*cos(turn));
            vec3 cloud = texture(TEXTURE,q/CANVAS).rgb;
            // Match the cleaned sky behind the painted petal in both samples.
            cloud = underLeaf(TEXTURE,cloud,q,vec2(845.0,163.0),vec2(9.0,7.0),vec2(-12.0,0.0));
            c = mix(c,cloud,gap*min(openSky(c),openSky(cloud)));
        }
        float open = smoothstep(497.0,508.0,p.x);
        c = flutter(c,p,258.0,vec2(-3.0,4.0),6.7,7.2,false,open*0.86*(1.0-smoothstep(565.0,667.0,p.y)));
        COLOR.rgb = c;
    }
}
