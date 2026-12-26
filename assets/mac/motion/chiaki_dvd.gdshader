// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"
#include "snow.gdshaderinc"

// Spacing in the painted balustrade narrows towards the right.
float balcony(vec2 p) {
    float y = p.y - 0.062*(p.x-652.0);
    float rail = band(y,216.5,230.1,1.3);
    float dx = p.x - (p.x<810.0 ? 659.5 : 838.0);
    float pitch = p.x<810.0 ? 22.0-0.0072*dx : 18.25-0.012*dx;
    float dist = abs(fract(dx/pitch+0.5)-0.5)*pitch;
    float post = smoothstep(227.0,230.0,y)*(1.0-smoothstep(2.0,3.7,dist));
    return max(rail,post);
}

// Each blade pivots from a fixed stem. Lower leaves follow the breeze later.
vec2 leaf_shift(vec2 p, vec2 stem, float reach, float angle, float time) {
    vec2 d = p-stem;
    float wind = 0.78*sin(3.0*time-0.76-0.0027*stem.y)
               + 0.22*sin(2.0*time+0.52-0.005*stem.y);
    float turn = angle*wind*smoothstep(0.0,9.0,d.y)
               * (1.0-smoothstep(reach+2.0,reach+7.0,d.y));
    return d*(cos(turn)-1.0)+vec2(d.y,-d.x)*sin(turn);
}

void fragment() {
    vec2 p = UV*CANVAS;
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec3 c = COLOR.rgb;
    if (p.x>540.0 && p.x<632.0 && p.y>64.0 && p.y<293.0) {
        float breeze = TAU*detail_phase;
        vec2 offset;
        if (p.x<577.0) {
            // The book spines end at x=539 and the diagonal shelf at y=166.
            if (p.y<215.0) {
                offset = leaf_shift(p,vec2(558.0,167.0),27.0,0.095,breeze)
                       * band(p.x,544.0,562.0,3.0);
            } else {
                offset = leaf_shift(p,vec2(559.0,257.0),28.0,0.134,breeze)
                       * band(p.x,543.5,566.0,3.2);
            }
        } else if (p.y<116.0) {
            offset = leaf_shift(p,vec2(598.0,65.0),35.0,0.055,breeze)
                   * band(p.x,600.0,629.0,3.0);
        } else if (p.y<214.0) {
            offset = leaf_shift(p,vec2(586.0,172.0),33.0,0.072,breeze)
                   * band(p.x,590.0,611.0,3.0);
        } else {
            offset = leaf_shift(p,vec2(593.0,218.0),34.0,0.089,breeze)
                   * band(p.x,595.0,617.0,3.0);
        }
        vec3 moved = texture(TEXTURE,UV+offset/CANVAS).rgb;
        // Cover both the old and the new silhouette without shifting the backdrop.
        vec3 green = vec3(-0.5,1.0,-0.5);
        float leaf = max(dot(c,green),dot(moved,green));
        float mask = p.x<577.0 ? smoothstep(-0.044,-0.018,leaf)
                               : smoothstep(-0.076,-0.035,leaf);
        c = mix(c,moved,mask);
    }
    // A snowy balcony. Keep the curtains, sash and rail in front of the flakes.
    float glass = band(p.x,653.0+0.019*p.y,797.5,1.4)+band(p.x,818.5,956.0-0.036*p.y,1.6);
    glass *= band(p.y,33.0+0.21*(p.x-652.0),289.5+0.012*(p.x-652.0),1.6);
    if (glass>0.0) {
        float outside = glass*(1.0-balcony(p));
        float snow = flurry(p,-1.0,0.92);
        c = mix(c,vec3(0.91,0.93,1.0),0.54*snow*outside);
    }
    if (p.x>1001.0 && p.x<1110.0 && p.y>223.0 && p.y<314.0) {
        // Follow the curved screen and leave the lamp's warm reflection intact.
        vec2 tv = (p-vec2(1055.5,268.5))/vec2(53.0,43.0);
        vec2 t2 = tv*tv;
        float face = band(p.x,1003.4+4.1*t2.y,1107.3-1.4*t2.y,1.35)
                   * band(p.y,225.8+3.6*t2.x-2.8*tv.x,311.7-2.1*t2.x,1.45);
        face *= smoothstep(0.08,0.18,c.b-c.r);
        float falloff = 0.53+0.47*oval(tv,vec2(1.25,1.15));
        float t = TAU*accent_phase;
        float glow = 0.018+0.050*sin(3.0*t-1.23)+0.012*sin(2.0*t-0.38);
        c += vec3(0.26,0.54,1.0)*face*falloff*glow;
    }
    if (p.x>863.0 && p.x<996.0 && p.y>431.0 && p.y<500.0) {
        float a = TAU*scene_phase;
        float sway = 0.84*sin(2.0*a-0.72)+0.16*sin(3.0*a-0.50);
        // Rotate the painted reflection in the disc's own plane. Keeping its
        // radius fixed prevents the outer edge or dark spindle from sliding.
        vec2 disk = p-vec2(929.5,465.4);
        disk.y -= 0.028*disk.x;
        vec2 plane = disk/vec2(65.7,32.7);
        float hub = length((disk+vec2(0.0,1.8))/vec2(22.6,11.3));
        float film = smoothstep(1.03,1.18,hub)*(1.0-smoothstep(0.924,0.985,length(plane)));
        if (film>0.0) {
            vec2 stripe = p-vec2(953.5,468.5);
            vec2 normal = vec2(0.695,0.719);
            // Fade the displacement out before it reaches the handwriting.
            float arc = band(dot(stripe,normal),-19.0,7.5,5.2);
            float turn = 0.127*sway*arc;
            vec2 q = plane*cos(turn)+vec2(-plane.y,plane.x)*sin(turn);
            vec2 delta = (q-plane)*vec2(65.7,32.7);
            delta.y += 0.028*delta.x;
            vec3 moving = texture(TEXTURE,UV+delta/CANVAS).rgb;
            float across = dot(stripe+delta,normal);
            float along = dot(stripe+delta,vec2(normal.y,-normal.x));
            float ridge = exp2(-0.053*across*across);
            float hue = 2.15-0.056*along+0.094*across+0.72*sway;
            vec3 prism = 0.62+0.38*cos(hue+vec3(0.0,-2.0944,2.0944));
            vec3 sheen = mix(moving,prism,0.46*ridge);
            c = mix(c,sheen,film*arc);
        }
    }
    COLOR.rgb = c;
}
