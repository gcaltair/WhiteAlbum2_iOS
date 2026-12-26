// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"
#include "snow.gdshaderinc"

// Trace the bottom rail of the blinds and the skyline of the desks separately
// in each pane. The shade cuts the fourth pane into two visible crescents.
float office_glass(vec2 p) {
    float top = 68.5 + 0.145*(p.x-489.0);
    if (p.x < 742.0) {
        float panes = band(p.x,490.0,530.5,1.0) + band(p.x,549.0,726.0,1.3);
        float sill = 261.0 + 11.0*smoothstep(565.0,590.0,p.x) + 10.0*band(p.x,593.0,635.0,5.0);
        return panes*band(p.y,top,sill,1.6);
    }
    if (p.x < 954.0) {
        float sill = 288.0 - 19.0*band(p.x,762.0,815.0,9.0)
                           - 33.0*band(p.x,825.0,879.0,6.0) - 12.0*band(p.x,878.0,912.0,4.0);
        return band(p.x,757.0,940.5,1.5)*band(p.y,top,sill,1.8);
    }
    if (p.x < 1100.0) {
        float x = p.x-1040.0;
        float arch = sqrt(max(0.0,1.0-x*x/(77.0*77.0)));
        float above = (1.0-smoothstep(1026.0,1031.0,p.x))*band(p.y,top,246.0-88.0*arch,1.6);
        float sill = 289.0 + 30.0*smoothstep(1001.0,1006.0,p.x) - 19.0*smoothstep(1065.0,1071.0,p.x);
        float below = band(p.y,251.0+0.23*x+15.0*arch,sill,1.5);
        return band(p.x,966.5,1079.0,1.4)*(above+below);
    }
    float panes = band(p.x,1117.0,1134.0,1.5) + band(p.x,1156.0,1220.0,1.5);
    float arm = band(p.y-0.54*(p.x-1120.0),155.0,189.0,1.5);
    return panes*band(p.y,top,248.0,1.5)*(1.0-arm);
}

// Warm air rises in two fine strands. They share a gentle room draught,
// but the curls from each opening form at different times.
float coffee_steam(vec2 p, vec2 mouth, float height, float seed, float cycle) {
    vec2 q = (mouth-p)/height;
    float h = q.y;
    if (h <= 0.0 || h >= 1.0 || abs(q.x) > 0.52) return 0.0;
    float a = TAU*cycle;
    float billow = 10.0*h-12.0*a+seed;
    float eddy = 16.0*h-17.0*a+2.1*seed;
    float draft = h*(0.105*sin(2.0*a-0.64) + 0.057*sin(5.0*a+1.9*seed));
    float x = q.x-draft-(0.012+0.084*h)*sin(billow+0.48*sin(eddy));
    float width = 0.036+0.073*h+0.014*cos(eddy);
    float left = (x-0.056*h*cos(eddy))/width;
    float right = (x+0.122*h*sin(billow+1.25))/(width*0.82);
    float vapor = 0.61*exp2(-1.2*left*left) + 0.39*exp2(-1.7*right*right);
    float air = 0.85+0.15*sin(eddy+19.0*q.x+0.64*cos(billow));
    return vapor*air*smoothstep(0.0,0.06,h)*(1.0-smoothstep(0.18,1.0,h));
}

void fragment() {
    vec2 p = UV*CANVAS;
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec3 c = COLOR.rgb;
    if (p.x > 488.0 && p.y < 322.0) {
        float glass = office_glass(p);
        if (glass > 0.0) {
            float snow = flurry(p,-1.0,1.03);
            c = mix(c,vec3(0.90,0.93,1.0),0.54*glass*snow);
        }
    }

    // The pick holds the bottom of the card still. Measure flex along the
    // paper's own tilted edges so the top can sway without moving the cream.
    if (p.x > 730.0 && p.x < 832.0 && p.y > 388.0 && p.y < 454.0) {
        vec2 d = p-vec2(790.0,454.0);
        float height = -d.y-0.34*d.x;
        float flex = band(d.x-0.34*d.y,-37.0,35.0,4.0)*band(height,10.0,49.0,7.0);
        flex *= smoothstep(0.0,8.0,-d.y);
        float a = TAU*detail_phase;
        float angle = 0.048*flex*(0.78*sin(3.0*a-1.06)+0.22*sin(5.0*a-1.0));
        vec2 offset = d*(cos(angle)-1.0)+vec2(-d.y,d.x)*sin(angle);
        vec3 moved = texture(TEXTURE,UV+offset/CANVAS).rgb;
        float paper = smoothstep(0.32,0.72,max(c.r,moved.r));
        c = mix(c,moved,paper);
    }

    // The shade at (1040,246) tilts left. Project its axis onto the desk,
    // following the receding edge and the foreshortening of the plates.
    if (p.x > 636.0 && p.y > 423.0 && p.y < 642.0) {
        float a = TAU*scene_phase;
        float intensity = 0.78*sin(2.0*a-0.84) + 0.22*sin(3.0*a-1.19);
        vec2 q = p-vec2(1040.0-0.232*(526.0-246.0),526.0);
        q.y += 0.068*q.x;
        vec2 ellipse = q/vec2(336.0,122.0);
        float pool = 1.0-smoothstep(0.05,1.0,dot(ellipse,ellipse));
        float back = mix(-98.0,-52.0,smoothstep(1064.0,1121.0,p.x));
        pool *= smoothstep(back,back+44.0,q.y)*(1.0-smoothstep(43.0,91.0,q.y));

        // Keep the card, cans, keyboard and foreground doll out of the pool.
        vec2 pin = p-vec2(790.0,454.0);
        float card = band(pin.x-0.32*pin.y,-34.0,30.0,2.0)*band(pin.y+0.32*pin.x,-46.0,4.0,1.8);
        float front = band(p.x,868.0,936.0,2.0)*(1.0-smoothstep(502.0,507.0,p.y));
        float rear = band(p.x,916.0,980.0,2.0)*(1.0-smoothstep(481.0,487.0,p.y));
        float dx = p.x-1105.0;
        float keys = smoothstep(-3.0,3.0,dx)*band(p.y,492.0-0.42*dx,517.0+0.405*dx,3.0);
        float doll = band(p.x,906.0,1034.0,10.0)*smoothstep(566.0,578.0,p.y);
        pool *= 1.0-max(max(front,rear),max(max(card,keys),doll));

        // The painted highlights take the most light. Preserve contact shadows
        // and leave headroom in the white icing at the top of the cycle.
        float lit = smoothstep(0.39,0.91,0.66*c.r+0.34*c.g);
        vec3 direct = c*vec3(1.0,0.87,0.61)*lit*pool;
        vec3 bright = min(0.078*direct,0.60*(vec3(1.0)-c));
        c += mix(-0.152*direct,bright,0.5+0.5*intensity);
    }
    if (p.x > 851.0 && p.x < 972.0 && p.y > 312.0 && p.y < 400.0) {
        float vapor = coffee_steam(p,vec2(891.0,400.0),76.0,1.74,accent_phase) +
                 0.86*coffee_steam(p,vec2(938.0,376.0),64.0,4.12,accent_phase);
        c = mix(c,vec3(1.0,0.92,0.81),0.235*vapor);
    }
    COLOR.rgb = c;
}
