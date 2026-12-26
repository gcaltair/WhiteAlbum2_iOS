// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"

void fragment() {
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec2 p = UV*CANVAS;
    vec3 c = COLOR.rgb;

    // The three scalloped hems hang free. Keep the top, heavy drape and
    // the narrow strip beside the window frame fixed.
    if (p.x>464.0 && p.x<649.0 && p.y<426.0) {
        float hem = 416.0-66.0*smoothstep(511.0,530.0,p.x)-34.0*smoothstep(574.0,600.0,p.x);
        float lace = band(p.x,480.0,633.0-0.087*p.y,15.0);
        lace *= smoothstep(0.0,hem,p.y)*(1.0-smoothstep(hem-3.0,hem+9.0,p.y));
        float a = TAU*accent_phase;
        float sway = sin(2.0*a)+0.22*sin(5.0*a)*cos(0.048*p.x-0.005*p.y);
        vec2 shift = vec2(2.85*sway,-0.42*sway*sway);
        c = texture(TEXTURE,UV-lace*shift/CANVAS).rgb;
    }

    // Two sparse layers behind the lace, sash and snow on the sill.
    // drift() follows the independent snowfall clock in common.gdshaderinc.
    if (p.y<298.0 && p.x>630.0) {
        float edge = 657.0-0.087*p.y;
        float glass = band(p.x,edge+2.0,876.0,2.4)+smoothstep(973.0,977.0,p.x+0.009*p.y);
        float sill = 207.0+0.134*(p.x-639.0);
        glass *= 1.0-smoothstep(sill-3.0,sill+2.0,p.y);
        if (glass>0.0) {
            vec3 r;
            vec2 d = drift(p,60.0,vec2(-2.0,9.0),13.0,r);
            float snow = (0.32+0.31*r.z)*oval(d,vec2(1.1,1.35)*(0.85+0.75*r.x));
            d = drift(p,104.0,vec2(-3.0,11.0),9.1,r);
            d.x += 0.21*d.y;
            snow += (0.35+0.38*r.z)*oval(d,vec2(1.85,2.35)*(0.85+0.72*r.x));
            float frost = smoothstep(0.65,0.90,c.r);
            c = mix(c,vec3(1.0,0.96,0.99),0.86*glass*min(1.0,snow)*(1.0-0.88*frost));
        }
    }

    // Pick out the painted ice from the original colour so passing snow
    // never catches the reflection. The sweep fades clear of both tips.
    vec2 crystal = p-vec2(1054.5,129.5);
    if (max(abs(crystal.x),abs(crystal.y))<41.0) {
        float ice = smoothstep(0.60,0.81,COLOR.r)*(1.0-smoothstep(36.5,40.5,length(crystal)));
        float slide = fract(3.0*detail_phase+0.15);
        float along = dot(crystal,vec2(0.866,0.5))-mix(-64.0,64.0,slide);
        float sheen = exp2(-along*along/144.0)*band(slide,0.06,0.94,0.06);
        c = mix(c,vec3(1.0,0.995,1.0),0.88*ice*sheen);
    }

    // The screen and the wood between the letter and phone share one fade.
    if (p.x>894.0 && p.y>330.0 && p.y<548.0) {
        float t = scene_phase*24.0;
        float wake = smoothstep(0.08,2.15,t)*(1.0-smoothstep(2.95,7.2,t)) +
                     smoothstep(12.75,15.12,t)*(1.0-smoothstep(16.15,20.65,t));
        float lcd = band(p.x,1131.0-0.413*(p.y-338.5),1192.5-0.396*(p.y-350.0),1.05);
        lcd *= band(p.y,338.5+0.192*(p.x-1131.0),425.65+0.256*(p.x-1095.0),1.05);
        c *= 1.0+lcd*(0.27*wake-0.25);

        float paper = 1024.0-0.438*(p.y-373.0)-0.62*max(0.0,p.y-484.0);
        float phone = 1070.0-0.42*(p.y-455.0)-0.68*max(0.0,p.y-455.0);
        float wood = band(p.x,paper,phone,2.0)*band(p.y,402.0,533.0,12.0);
        vec2 offset = p-vec2(1041.0,460.0);
        offset.y += 0.52*offset.x;
        float spill = oval(offset,vec2(66.0,33.0))*(0.72+0.56*c.g);
        c += vec3(0.40,0.71,1.0)*0.12*wood*spill*wake;
    }
    COLOR.rgb = c;
}
