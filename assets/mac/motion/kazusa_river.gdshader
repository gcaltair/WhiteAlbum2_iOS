// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"
#include "leaves.gdshaderinc"

// Both the original and displaced samples must be water. Keep the warm
// reflections in the river while excluding the green blades in front of it.
float river_color(vec3 color) {
    return smoothstep(0.76,0.86,color.b)*smoothstep(-0.17,-0.04,color.b-color.r);
}

void fragment() {
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec2 p = UV*CANVAS;
    float scene = smoothstep(430.0,488.0,p.x);
    if (scene > 0.0) {
        vec3 c = COLOR.rgb;
        // Follow the leaning stalks so each seed head bends with its stem.
        // Taper the motion to zero above the roots and distant skyline.
        if (p.x < 812.0 && p.y > 392.0 && p.y < 547.0) {
            float stem = p.x+0.57*(p.y-450.0);
            float height = p.y-0.33*(p.x-523.0);
            float tips = smoothstep(392.0,419.0,p.y)*smoothstep(396.0,423.0,height)
                *(1.0-smoothstep(454.0,540.0,height))*(1.0-smoothstep(500.0,547.0,p.y));
            float clumps = max(1.0-smoothstep(673.0,694.0,stem),
                max(band(stem,734.0,756.0,17.0),band(stem,818.0,836.0,16.0)));
            float weight = tips*clumps*smoothstep(434.0,482.0,p.x)
                *(1.0-smoothstep(789.0,812.0,p.x));
            float breeze = TAU*detail_phase;
            float sway = 3.4*sin(4.0*breeze-0.017*(stem-470.0))
                       + 1.1*sin(7.0*breeze-0.038*(stem-470.0)+1.3);
            vec2 bend = vec2(sway,0.47*sway+0.035*sway*sway)*weight;
            c = texture(TEXTURE,UV-bend/CANVAS).rgb;
        }
        float bank = 628.0+0.19*(p.x-846.0);
        float river = smoothstep(852.0,937.0,p.x)*smoothstep(623.0,629.0,p.y)
            *(1.0-smoothstep(bank-13.0,bank+1.0,p.y))*river_color(c);
        if (river > 0.0) {
            float a = TAU*scene_phase;
            vec2 q = p-vec2(1162.0,626.0);
            float grain = softNoise(q*vec2(0.037,0.17));
            float swell = sin(0.35*q.y-0.022*q.x+3.0*a);
            float wave = sin(0.94*q.y-0.049*q.x+7.0*a+1.6*grain+0.55*swell);
            float ripple = sin(1.63*q.y+0.073*q.x-5.0*a+2.3*grain);
            vec2 shift = vec2(2.35*wave+1.05*swell,0.52*ripple+0.28*wave);
            vec3 water = texture(TEXTURE,UV+shift/CANVAS).rgb;
            float mask = river*river_color(water);

            // The same wave crests carry the sunlit streaks under the bridge.
            float crest = wave+0.5*ripple;
            float sun = exp2(-q.x*q.x/9500.0)*(1.0-smoothstep(666.0,703.0,p.y));
            float light = 0.09*crest+0.48*smoothstep(0.70,1.43,crest)*(0.25+0.75*grain);
            water += (vec3(1.0,0.97,0.94)-water)*light*(0.12+0.85*sun);
            c = mix(c,water,mask);
        }
        // Reconstruct the clear sky once along the painted flight path.
        float trail = p.y-153.5+0.322*(p.x-1200.0);
        if (p.x > 904.0 && abs(trail) < 7.0) {
            vec2 axis = p-vec2(0.0,trail);
            vec2 dy = vec2(0.0,9.0);
            float across = 0.5+trail/18.0;
            vec3 sky = mix(texture(TEXTURE,(axis-dy)/CANVAS).rgb,
                           texture(TEXTURE,(axis+dy)/CANVAS).rgb,across);
            float strip = band(trail,-4.5,4.5,1.8);
            c = mix(c,sky,strip*band(p.x,925.0,1209.0,6.0));

            // Move only the light of the original jet and its wake together.
            // The wake dissolves beyond the right edge before the next pass.
            float flight = fract(accent_phase+0.318);
            vec2 offset = vec2(1.0,-0.322)*(456.0*flight-285.0);
            vec2 src = p-offset;
            if (src.x > 919.0 && src.x < 1209.0) {
                float background = mix(texture(TEXTURE,(axis-offset-dy)/CANVAS).r,
                                       texture(TEXTURE,(axis-offset+dy)/CANVAS).r,across);
                float painted = texture(TEXTURE,src/CANVAS).r;
                float ink = clamp((painted-background-0.008)/max(0.01,1.0-background),0.0,1.0);
                float visibility = smoothstep(904.0,961.0,p.x)*band(flight,0.05,0.91,0.05);
                c = mix(c,vec3(0.99,0.99,1.0),ink*strip*visibility);
            }
        }
        c = flutter(c,p,144.0,vec2(5.0,7.0),10.5,3.8,false,0.76);
        c = flutter(c,p,232.0,vec2(4.0,5.0),7.3,6.4,false,0.88);
        c = flutter(c,p,370.0,vec2(4.0,4.0),12.9,9.1,false,0.85);
        COLOR.rgb = mix(COLOR.rgb,c,scene);
    }
}
