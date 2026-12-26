// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"

// Left and right outlines of the turned-up corner in the illustration.
vec2 corner_edges(float y) {
    float d = max(0.0,y-374.65);
    return vec2(1024.95-d*(0.083+0.0064*d), 1025.75+d*(1.045-0.023*d));
}

// Wrap the grain identities along the flow so each pass joins seamlessly.
float dust_grain(vec2 p, float cycle, float spacing, vec2 flow, float salt) {
    vec2 cell = p/spacing - cycle*flow + vec2(salt);
    vec2 id = floor(cell);
    id -= floor((id.y+0.5)/flow.y)*flow;
    vec3 r = seed3(id+vec2(salt));
    float a = TAU*cycle;
    vec2 eddy = vec2(0.135*sin(2.0*a+TAU*r.z),0.103*cos(3.0*a+TAU*r.x));
    vec2 d = (fract(cell)-0.5-0.49*(r.xy-0.5)-eddy)*spacing;
    float glint = 0.75+0.25*sin(3.0*a+TAU*(r.z+r.y));
    return glint*(0.38*oval(d,vec2(1.05+0.52*r.x))+0.075*oval(d,vec2(2.4+r.z)));
}

void fragment() {
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec2 p = UV * CANVAS;
    if (p.x > 1140.0 && (p.y < 200.0 || p.y > 374.0)) {
        // Trace the red velvet above the tieback and the two overlapping hems.
        float edge = min(1206.25 - 0.0275*p.y, 1277.4 - 0.1415*p.y);
        if (p.y < 200.0) {
            edge = 1150.4 + p.y*(0.139 + 0.00060*p.y) + 0.05*max(p.y-160.0,0.0);
        }

        // The outer folds follow the free edge with a small delay.
        float a = TAU * scene_phase;
        float lag = 0.0017*max(p.y-374.0,0.0) + 0.005*max(p.x-edge,0.0);
        float swing = 0.5 - 0.39*cos(2.0*a+1.18-lag) - 0.11*cos(3.0*a+0.80-1.35*lag);
        float top = smoothstep(0.0,94.0,p.y) * (1.0-smoothstep(96.0,200.0,p.y));
        float hem = smoothstep(374.0,712.0,p.y);
        float travel = (2.9*top + 13.0*hem) * (1.0-smoothstep(1218.0,1280.0,p.x));

        // Swing into the stage, revealing the untouched background on the return.
        float src_x = p.x + travel*swing;
        float velvet = smoothstep(edge-1.9,edge-0.45,src_x);
        vec3 cloth = texture(TEXTURE,vec2(src_x/CANVAS.x,UV.y)).rgb;
        COLOR.rgb = mix(COLOR.rgb,cloth,velvet);
    }

    if (p.x > 1010.0 && p.x < 1053.0 && p.y > 366.0 && p.y < 406.0) {
        float a = TAU * accent_phase;
        float gust = smoothstep(-0.27,0.95,sin(3.0*a-0.38)) *
                     (0.82+0.12*sin(7.0*a-1.1)+0.06*sin(13.0*a+1.35));
        // A curved page turns about its crease. The tip bends furthest.
        float h = clamp((392.6-p.y)/(17.95+4.2*gust),0.0,1.0);
        vec2 bend = gust*h*vec2(7.4*(1.24-0.24*h),4.2*h);
        vec2 src = p+bend;
        vec2 rest = corner_edges(p.y);
        vec2 edge = corner_edges(src.y);

        // Extend the lower sheet along its sloping top edge into the exposed strip.
        float gap = max(rest.y+2.3-p.x,0.0);
        vec3 below = texture(TEXTURE,UV+gap*vec2(1.0,0.21)/CANVAS).rgb;
        float reveal = band(p.x,rest.x-0.85,rest.y+1.15,0.85) *
                       smoothstep(373.7,374.8,p.y)*smoothstep(0.0,1.5,bend.x);
        vec3 paper = mix(COLOR.rgb,below,reveal);
        float flap = band(src.x,edge.x-0.9,edge.y+0.9,0.65) *
                     (1.0-smoothstep(392.35,393.3,src.y))*smoothstep(373.7,374.8,src.y);
        vec3 corner = texture(TEXTURE,src/CANVAS).rgb;
        corner *= 1.0+gust*h*mix(-0.09,0.04,smoothstep(0.68,0.87,corner.r));
        // As the paper lifts, its shadow spreads across the stationary page.
        float shadow = oval(p-vec2(1034.0,395.6),vec2(7.4,3.2));
        paper *= 1.0-0.14*gust*shadow;
        COLOR.rgb = mix(paper,corner,flap);
    }

    if (p.x > 780.0 && p.x < 1020.0 && p.y > 65.0 && p.y < 311.0) {
        // The painted cone widens from the lamp and ends behind the chair.
        float z = p.y-51.0;
        float left = 780.0+0.32*z;
        float right = min(802.0+1.20*z,979.0+0.154*z);
        float beam = smoothstep(0.0,18.0,p.x-left)*smoothstep(0.0,20.0,right-p.x)*
                     smoothstep(65.0,92.0,p.y)*(1.0-smoothstep(245.0,311.0,p.y));
        beam *= 1.0-smoothstep(246.0,259.0,p.y)*smoothstep(956.0,981.0,p.x+0.20*(p.y-260.0));
        beam *= smoothstep(0.0,0.07,COLOR.r-COLOR.b);
        if (beam > 0.0) {
            float dust = dust_grain(p,detail_phase,42.0,vec2(-2.0,3.0),4.3) +
                         0.63*dust_grain(p,detail_phase,58.0,vec2(2.0,-2.0),7.9);
            COLOR.rgb += vec3(1.0,0.76,0.46)*beam*dust;
        }
    }
}
