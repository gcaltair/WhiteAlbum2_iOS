// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"

// Outer edge of the sheer and the curved hem above the guitar.
float sheer_edge(float y) {
    float t = y*0.01;
    float x = 563.4 + t*(8.37 + t*(7.41 + t*(-1.60 + t*0.382)));
    return min(685.1,x+13.0*smoothstep(274.0,338.0,y));
}

float hem(float x) {
    float arc = 336.9 + 0.009*(x-626.0)*(x-626.0);
    float turn = 348.1 - 0.13*(x-652.0);
    float curl = 363.2 - 0.040*(x-670.0)*(x-670.0);
    float edge = mix(arc,turn,smoothstep(646.4,650.8,x));
    return max(edge,min(curl,347.6+2.1*(x-656.4)));
}

// Continue the painted rail horizontally and the mullion vertically in
// the narrow strip of window uncovered when the curled tip rises.
vec3 behind_hem(sampler2D art, vec2 p) {
    vec2 pane = vec2(p.x,349.0+0.22*(p.y-338.0));
    vec2 rail = vec2(690.0+0.5*(p.x-655.0),p.y);
    vec2 post = vec2(p.x,366.0+0.12*(p.y-356.0));
    vec3 glass = mix(texture(art,pane/CANVAS).rgb,texture(art,rail/CANVAS).rgb,
                     smoothstep(648.0,655.0,p.x));
    float frame = band(p.x,665.0,680.0,2.0)*(1.0-band(p.y,353.7,361.0,1.1));
    return mix(glass,texture(art,post/CANVAS).rgb,frame);
}

void fragment() {
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec2 p = UV*CANVAS;
    if (p.x>524.0 && p.x<703.0 && p.y>57.0 && p.y<405.0) {
        // One breeze travels down the fabric from the fixed pleats.
        float a = TAU*scene_phase;
        float lag = 0.005*(335.0-p.y) + 0.002*(667.0-p.x);
        float wind = 0.5 + 0.34*sin(3.0*a+lag-0.82)
                         + 0.11*sin(5.0*a+1.4*lag-0.70)
                         + 0.05*sin(7.0*a+1.8*lag-1.18);
        float fold = sin(0.086*p.x-0.024*p.y-4.0*a+wind);
        float neck = band(p.x,570.0,617.0,12.0)*smoothstep(294.0,335.0,p.y);
        float slack = smoothstep(57.0,335.0,p.y)*smoothstep(524.0,566.0,p.x)
                    * (1.0-neck)*(1.0-smoothstep(393.0,403.0,p.y));
        float sweep = mix(7.5,13.0,smoothstep(548.0,645.0,p.x));
        float lift = smoothstep(149.0,250.0,p.y)*mix(2.5,9.0,smoothstep(560.0,674.0,p.x));
        lift *= 1.0-smoothstep(313.0,351.0,p.y)*(1.0-smoothstep(580.0,610.0,p.x));
        vec2 q = p + slack*wind*vec2(-sweep-1.4*fold,lift*(1.0+0.13*fold));

        // Clip the moving silhouette in the illustration's original coordinates.
        float outside = q.x-sheer_edge(q.y);
        vec3 back = COLOR.rgb;
        if (p.x>605.0 && p.y>316.0) {
            outside = max(outside,q.y-hem(q.x));
            float gap = max(p.x-sheer_edge(p.y),p.y-hem(p.x));
            if (gap<1.6 && outside>-1.0 && slack>0.0) {
                float reveal = (1.0-smoothstep(0.0,1.6,gap))*smoothstep(0.0,0.9,slack*wind*lift);
                back = mix(back,behind_hem(TEXTURE,p),reveal);
            }
        } else if (p.y>340.0) {
            // The hanging panel folds back at the rail, left of the headstock.
            float side = max(585.5-0.9*(q.y-341.0),563.0+0.225*(q.y-364.0));
            outside = q.x-side;
        }
        float silk = 1.0-smoothstep(-1.0,0.55,outside);
        COLOR.rgb = mix(back,texture(TEXTURE,q/CANVAS).rgb,silk);
    }

    // One patch of late sun slides along the two gilded bevels and falls
    // across the lacquer. The open score and the lid prop stop the light.
    if (p.x>895.0 && p.x<1084.0 && p.y>172.0 && p.y<333.0) {
        float a = TAU*accent_phase;
        vec2 lid = p-vec2(971.0,255.0);
        float rim = lid.y+1.228*lid.x;
        float prop = 1048.0-20.0*smoothstep(185.0,226.0,p.y)+0.466*max(p.y-226.0,0.0);
        float face = band(p.y,180.0,325.0,7.0)*(1.0-smoothstep(prop-10.0,prop-3.0,p.x));
        float travel = 71.0*sin(2.0*a-0.77+0.14*sin(a));
        float ray = lid.x-0.24*lid.y-travel;
        float sunlight = face*exp2(-0.0013*ray*ray);
        vec3 paint = COLOR.rgb;
        float bevel = band(rim,-7.0,7.0,1.6)*smoothstep(0.10,0.45,paint.r-paint.b);
        float warmth = smoothstep(0.004,0.071,paint.r-paint.g);
        float lacquer = smoothstep(4.0,10.0,rim)*exp2(-0.012*max(rim,0.0))*warmth;
        COLOR.rgb += sunlight*(vec3(1.0,0.78,0.48)*0.245*bevel+AMBER*0.106*lacquer);
    }

    // The loose upper corner of the score bends about a diagonal crease.
    // The binding, the lower pages and the music rest stay in place.
    if (p.x>936.0 && p.x<986.0 && p.y>324.0 && p.y<381.0) {
        float a = TAU*detail_phase;
        float wind = 0.5 + 0.33*sin(3.0*a-0.97) + 0.12*sin(5.0*a-0.80)
                         + 0.05*sin(8.0*a-1.0);
        float corner = smoothstep(-40.0,-1.0,p.x-984.1-0.52*(p.y-335.0));
        float bend = corner*wind*(0.92+0.08*sin(12.0*a+1.5));
        vec2 q = p+vec2(2.6*bend*bend,7.6*bend);

        // Follow the painted arch and slanted paper edge in source space.
        float top = 333.23+1.95*smoothstep(955.0,977.0,q.x)
                    -0.35*smoothstep(980.0,984.0,q.x);
        float side = 984.1-0.395*(q.y-335.0);
        float sheet = 1.0-smoothstep(-0.8,0.65,max(q.x-side,top-q.y));
        vec2 ink = vec2(min(q.x,side-0.72),max(q.y,top+0.72));
        vec3 paper = texture(TEXTURE,ink/CANVAS).rgb;
        paper *= 1.0-vec3(0.035,0.095,0.12)*bend*bend;
        paper += vec3(0.07,0.16,0.14)*bend*(1.0-corner);

        // Shade the exposed stack without displacing the dark piano behind it.
        vec3 base = COLOR.rgb;
        float shadow = bend*smoothstep(0.63,0.92,base.r);
        base *= 1.0-vec3(0.24,0.31,0.32)*shadow;
        COLOR.rgb = mix(base,paper,sheet*smoothstep(0.0,0.11,bend));
    }
}
