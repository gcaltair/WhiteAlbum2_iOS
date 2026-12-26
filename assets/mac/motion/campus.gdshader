// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"
#include "leaves.gdshaderinc"

// Sunset gives lit bricks a red cast. The blue-grey shadows and the
// mortar have much less of it. Reject the gold of fallen leaves.
float sunlit(vec3 brick) {
    float gold = smoothstep(0.15,0.24,brick.g-brick.b);
    return clamp((brick.r-brick.b+0.015)*2.45,0.0,1.0)*(1.0-gold);
}

// Smooth along the painted boughs so the paving pattern stays in place.
float path_light(sampler2D art, vec2 p, vec2 along) {
    vec2 uv = p/CANVAS;
    vec2 step_uv = along/CANVAS;
    vec2 across = vec2(0.0,1.15)/CANVAS;
    return 0.36*sunlit(texture(art,uv).rgb)
         + 0.20*(sunlit(texture(art,uv+step_uv).rgb)+sunlit(texture(art,uv-step_uv).rgb))
         + 0.12*(sunlit(texture(art,uv+across).rgb)+sunlit(texture(art,uv-across).rgb));
}

void fragment() {
    vec2 p = UV*CANVAS;
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec3 c = COLOR.rgb;
    // Look out from beneath the stone lintel. Keep the foreground pillar still.
    float opening = smoothstep(480.0,483.0,p.x)*smoothstep(84.0,87.0,p.y+(p.x-480.0)*0.17);
    if (opening > 0.0) {
        // The long bough above the walk bends across its axis. Pin its
        // base, the stone lintel and the two loose leaves painted below it.
        if (p.y < 264.0 && p.x > 725.0) {
            float bough = smoothstep(725.0,882.0,p.x)*(1.0-smoothstep(968.0,1006.0,p.x));
            bough *= smoothstep(89.0,109.0,p.y+(p.x-480.0)*0.17);
            bough *= 1.0-smoothstep(90.0,99.0,p.y+0.5*min(p.x-867.0,0.0));
            // The far crown is upright. Leave a still strip along the roof.
            float tips = smoothstep(1148.0,1202.0,p.x)*(1.0-smoothstep(1260.0,1280.0,p.x));
            tips *= smoothstep(0.0,12.0,p.y)*(1.0-smoothstep(92.0,126.0,p.y));
            float gold = band(p.x,1146.0,1227.0,26.0)*band(p.y,168.0,243.0,21.0);
            vec2 flex = vec2(1.5,2.25)*bough + vec2(2.6,-0.65)*tips + vec2(1.6,-0.7)*gold;
            if (flex.x > 0.0) {
                float gust = TAU*accent_phase;
                float delay = 0.002*(p.x-900.0);
                float sway = 0.82*sin(2.0*gust-0.49-delay)
                           + 0.18*sin(5.0*gust-0.74+0.023*(p.x+p.y-965.0));
                vec3 bent = texture(TEXTURE,UV-flex*sway/CANVAS).rgb;
                // Against the facade, move only the yellow leaf silhouettes.
                float edge = max(min(c.r-c.b,2.5*(c.g-c.b)),min(bent.r-bent.b,2.5*(bent.g-bent.b)));
                c = mix(c,bent,gold > 0.0 ? smoothstep(0.035,0.24,edge) : 1.0);
            }
        }
        // Two classrooms above the entrance. Follow individual panes and
        // transoms, leaving the frames and branches in front of them dark.
        if (p.x > 899.0 && p.x < 1066.0 && p.y > 213.0 && p.y < 324.0) {
            float lower = band(p.x,1025.5,1036.9,1.0)+band(p.x,1039.4,1050.9,1.0)
                        + band(p.x,1053.5,1064.2,1.0);
            lower *= band(p.y,306.5,321.9,1.0)+0.65*band(p.y,301.4,304.7,0.8);
            float upper = band(p.x,901.0,912.1,1.0)+band(p.x,914.6,926.9,1.0);
            upper *= band(p.y,219.0,233.0,1.0)+0.65*band(p.y,215.0,217.6,0.8);
            float glass = smoothstep(-0.02,0.095,c.b-c.r)*smoothstep(0.04,0.13,c.b-c.g);
            // Each light settles for several seconds before fading out.
            float t = 24.0*detail_phase;
            lower *= smoothstep(0.0,3.7,t)*(1.0-smoothstep(9.6,14.8,t));
            upper *= smoothstep(6.4,11.3,t)*(1.0-smoothstep(16.7,22.4,t));
            float lamp = lower*(0.60+0.25*oval(p-vec2(1042.0,315.0),vec2(19.0,9.0)))
                       + upper*(0.56+0.23*oval(p-vec2(915.0,228.0),vec2(15.0,9.0)));
            c = mix(c,vec3(1.0,0.76,0.51),glass*lamp);
        }
        // Stay inside the brick path, short of the bicycle rack and drain.
        float path = smoothstep(765.0,935.0,p.x)*(1.0-smoothstep(1240.0,1280.0,p.x));
        path *= smoothstep(451.0,482.0,p.y-0.20*max(0.0,p.x-1000.0));
        path *= 1.0-smoothstep(563.0,600.0,p.y-0.15*(p.x-560.0));
        if (path > 0.0) {
            float a = TAU*scene_phase;
            float depth = clamp((p.y-445.0)/185.0,0.0,1.0);
            float slope = mix(0.08,0.24,depth);
            float branch = p.y-slope*(p.x-960.0)-545.0;
            float wind = 0.80*sin(2.0*a-0.42+0.009*branch)
                       + 0.20*sin(5.0*a-0.85+0.041*branch);
            vec2 shift = vec2(13.0,-4.0)*wind*mix(0.28,1.0,depth);
            vec2 along = vec2(1.0,slope)*mix(2.2,3.8,depth);
            float change = path_light(TEXTURE,p-shift,along)-path_light(TEXTURE,p,along);
            c += vec3(0.39,0.18,0.027)*change*path;
        }
        // Leaves far down the path land earlier than those by the doorway.
        c = underLeaf(TEXTURE,c,p,vec2(573.5,390.0),vec2(12.0,9.0),vec2(-15.0,0.0));
        c = underLeaf(TEXTURE,c,p,vec2(893.0,107.0),vec2(15.0,10.0),vec2(19.0,4.0));
        c = underLeaf(TEXTURE,c,p,vec2(943.0,131.0),vec2(12.0,7.0),vec2(-26.0,0.0));
        c = underLeaf(TEXTURE,c,p,vec2(1121.0,495.0),vec2(14.0,10.0),vec2(26.0,2.0));
        c = underLeaf(TEXTURE,c,p,vec2(1176.0,526.0),vec2(17.0,13.0),vec2(-32.0,-3.0));
        c = underLeaf(TEXTURE,c,p,vec2(520.0,490.0),vec2(8.0,6.0),vec2(-12.0,0.0));
        c = flutter(c,p,158.0,vec2(4.0,7.0),6.0,4.4,true,0.79*(1.0-smoothstep(402.0,486.0,p.y)));
        c = flutter(c,p,246.0,vec2(3.0,7.0),8.1,7.8,true,0.97*(1.0-smoothstep(505.0,604.0,p.y)));
        c = flutter(c,p,382.0,vec2(3.0,5.0),2.3,12.2,true,0.95*(1.0-smoothstep(645.0,710.0,p.y)));
        COLOR.rgb = mix(COLOR.rgb,c,opening);
    }
}
