// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"
#include "snow.gdshaderinc"

float paneMask(vec2 p) {
    float pane = band(p.x,499.4,574.6,0.9)+band(p.x,604.0,615.0,0.8)
               + band(p.x,638.4,1162.2,1.0)+smoothstep(1218.3,1220.0,p.x);
    pane *= 1.0-smoothstep(484.4,486.0,p.y+0.114*p.x);
    if (pane>0.0 && p.x>996.0 && p.y>106.0) {
        // The shade is tilted. Its mouth and domed back have different profiles.
        vec2 q = p-vec2(1114.0,224.8);
        vec2 local = vec2(0.975*q.x+0.224*q.y,0.975*q.y-0.224*q.x);
        pane *= smoothstep(0.99,1.04,length(local/vec2(59.5,local.y>0.0 ? 12.4 : 75.5)));
        pane *= 1.0-band(p.x,1106.0,1163.0,2.0)*band(p.y,109.0,161.0,2.0);
        float arm = p.y-149.0-0.968*(p.x-1157.0);
        pane *= 1.0-band(arm,-7.6,7.6,1.3)*band(p.x,1155.0,1249.0,1.3);
        pane *= smoothstep(10.6,12.5,length(p-vec2(1247.4,236.7)));
        pane *= 1.0-band(p.x+0.349*(p.y-237.0),1239.9,1254.7,1.1)*smoothstep(235.0,237.0,p.y);
        // Bouquet, the neck of the vase and the tips of the pencils.
        float blooms = min(length((p-vec2(1060.0,287.0))/vec2(25.0,26.5)),
                           length((p-vec2(1098.0,307.0))/vec2(21.0,27.0)));
        blooms = min(blooms,length((p-vec2(1027.0,311.0))/vec2(28.0,25.0)));
        blooms = min(blooms,length((p-vec2(1067.0,326.0))/vec2(66.0,27.0)));
        pane *= smoothstep(0.96,1.08,blooms);
        pane *= 1.0-band(p.x,1048.0,1107.0,2.0)*smoothstep(342.0,347.0,p.y);
        pane *= 1.0-smoothstep(326.0,331.0,p.y)*band(p.x,1112.0,1174.0,2.0);
    }
    return pane;
}

// Separate the painted flakes from the lavender clouds by comparing both
// sides of each stroke. Two directions keep a neighbouring flake out of the fill.
vec3 skySnow(sampler2D art, vec2 uv, vec3 col) {
    vec2 u = vec2(4.7,0.5)/CANVAS;
    vec2 v = vec2(3.4,3.7)/CANVAS;
    vec3 x = texture(art,uv+u).rgb+texture(art,uv-u).rgb;
    vec3 y = texture(art,uv+v).rgb+texture(art,uv-v).rgb;
    // Keep a sample crossing the dark sash from cutting a stripe in the sky.
    vec3 cloud = max(0.5*min(x,y),vec3(0.33,0.35,0.52));
    vec3 excess = max(col-cloud,vec3(0.0));
    return excess*smoothstep(0.024,0.074,min(excess.g,excess.b));
}

// Each band is an ellipse tilted on the cushion. Its far lip catches less light.
float ringFace(vec2 d, float slope) {
    d.y -= slope*d.x;
    float edge = length(d/vec2(18.5,8.95))-1.0;
    return exp2(-11.0*edge*edge)*mix(0.40,1.0,smoothstep(-4.0,4.0,d.y));
}

// Positive distances are on the page, inside its curved foot and diagonal edge.
float paperEdge(vec2 d) {
    float foot = -d.y-d.x*(0.139+0.00064*d.x);
    float side = (0.956*d.y-d.x)*0.72;
    return min(foot,side);
}

void fragment() {
    vec2 p = UV*CANVAS;
    vec3 c = COLOR.rgb;
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    float glass = paneMask(p);
    if (glass>0.0) {
        float sky = (1.0-smoothstep(154.0,192.0,p.y))*smoothstep(0.10,0.16,c.b-c.r);
        if (sky>0.0) {
            c -= 0.86*glass*sky*skySnow(TEXTURE,UV,c);
        }
        float snow = flurry(p,-1.0,1.08);
        c = mix(c,vec3(0.88,0.92,1.0),0.53*glass*snow);
    }
    if (p.x>986.0 && p.x<1176.0 && p.y>185.0 && p.y<358.0) {
        // The tilted shade and the petals beneath it share one gradual change in light.
        float a = TAU*accent_phase;
        float lamp = -0.74*cos(3.0*a+0.62)-0.26*cos(4.0*a-0.35);
        vec2 d = p-vec2(1114.0,224.8);
        vec2 q = vec2(0.975*d.x+0.224*d.y,0.975*d.y-0.224*d.x);
        float halo = oval(q-vec2(0.0,6.0),vec2(57.0,25.0));
        float pool = oval(vec2(q.x+0.26*q.y,q.y-60.0),vec2(61.0,84.0));
        float petals = band(p.y,262.0,347.0,6.0)*(1.0-glass)
                     * smoothstep(0.02,0.16,c.r-c.b)*smoothstep(0.49,0.77,c.r);
        float falloff = band(p.x,1000.0,1163.0,13.0)*band(p.y,201.0,344.0,14.0);
        float light = 0.077*halo+pool*(0.026*smoothstep(-5.0,18.0,q.y)+0.113*petals);
        c += vec3(1.0,0.74,0.43)*lamp*falloff*light;
    }
    if (p.x>1078.0 && p.x<1151.0 && p.y>510.0 && p.y<546.0) {
        // One soft reflection crosses both rings, then fades before the reset.
        float seconds = 8.0*fract(3.0*scene_phase);
        float x = p.x+0.24*(p.y-536.0)-(1075.0+22.0*seconds);
        float beam = band(seconds,0.22,3.45,0.22)*exp2(-0.020*x*x);
        float rim = max(ringFace(p-vec2(1103.5,529.2),-0.107),
                        ringFace(p-vec2(1126.1,526.0),0.158));
        float metal = smoothstep(0.025,0.18,c.r-c.b)*smoothstep(0.31,0.64,c.r);
        c += vec3(1.0,0.93,0.80)*beam*rim*(0.045+0.52*metal);
    }
    if (p.x>980.0 && p.x<1085.0 && p.y>538.0 && p.y<600.0) {
        vec2 d = p-vec2(1063.9,583.35);
        float a = TAU*detail_phase;
        float gust = (0.5-0.5*cos(3.0*a+0.52*sin(a)))*(0.92+0.08*cos(11.0*a-1.0));
        vec2 pull = vec2(1.4,7.7)*gust;
        // Invert a quadratic curl about a fixed crease. Its slope is zero
        // where it meets the flat page, so the illustration stays anchored.
        vec2 normal = vec2(0.017,0.016);
        float u = clamp(1.0+dot(d,normal),0.0,1.0);
        float bend = min(1.0,2.0*u/(1.0+sqrt(1.0-4.0*u*dot(pull,normal))));
        vec2 offset = pull*bend*bend;
        float edge = paperEdge(d+offset);
        if (offset.y>0.0 && edge>-20.0) {
            // Reveal the blank sheet below without copying the printed border.
            float open = smoothstep(0.0,1.65,offset.y);
            float rest = paperEdge(d);
            float lower = smoothstep(0.0,1.05,rest);
            vec3 under = mix(c,vec3(0.918,0.738,0.61),open*lower);
            float gap = max(0.0,-edge-0.14*offset.y)/(1.25+0.56*offset.y);
            float shadow = open*exp2(-gap*gap)*smoothstep(-7.0,-0.4,rest);
            under *= 1.0-vec3(0.33,0.37,0.31)*shadow;
            vec3 sheet = texture(TEXTURE,(p+offset)/CANVAS).rgb;
            float curl = 0.065*sin(PI*bend)-0.038*bend*bend;
            sheet += vec3(1.0,0.88,0.73)*gust*(curl-0.095*open*exp2(-2.5*edge*edge));
            c = mix(under,sheet,smoothstep(-0.82,0.38,edge));
        }
    }
    COLOR.rgb = c;
}
