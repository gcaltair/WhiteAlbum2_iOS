// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"

// Coverage and height above the tabletop. The rim receives light at the
// position of the foot, so the window projection follows the curved sides.
vec2 ceramic(vec2 p, vec2 rim, vec2 radii, float height, bool cup) {
    vec2 q = p-rim;
    float h = clamp(q.y/height,0.0,1.0);
    float u = q.x/radii.x;
    float v = q.y<0.0 ? q.y/radii.y : q.y/height;
    float dist = u*u+v*v;
    if (cup && q.y>0.0) {
        float base = max(0.0,5.0*v-4.0);
        dist = u*u*(1.0+0.24*h*h)+base*base;
    }
    float cover = 1.0-smoothstep(0.89,1.10,dist);
    return cover*vec2(1.0,height*(1.0-h));
}

void fragment() {
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec2 p = UV*CANVAS;
    if (p.x>1119.0 && p.x<1258.0 && p.y>143.0 && p.y<300.0) {
        // Pivot each trailing vine below the shelf. The longer one lags behind.
        // The cast silhouette on the sunlit wall follows the same stem angle.
        bool cast_shadow = p.x>1214.0;
        vec2 anchor = cast_shadow ? p-vec2(51.0,50.0) : p;
        float strand = smoothstep(1158.0,1171.0,anchor.x);
        vec2 stem = anchor-vec2(mix(1143.0,1184.0,strand),144.0);
        float a = TAU*accent_phase;
        float angle = 0.040*sin(3.0*a-0.79-0.46*strand)
                    + 0.009*sin(5.0*a-0.30-0.68*strand);
        angle *= smoothstep(0.0,14.0,stem.y);
        vec2 turn = vec2(-stem.y,stem.x)*sin(angle)+stem*(cos(angle)-1.0);
        vec3 moving = texture(TEXTURE,UV+turn/CANVAS).rgb;

        // Include both silhouettes to clear the original leaf edges while
        // leaving the vertical patch of sunlight behind the foliage in place.
        vec3 green = vec3(-1.16,2.16,-1.0);
        float leaf = smoothstep(-0.154,-0.074,max(dot(COLOR.rgb,green),dot(moving,green)));
        float edge = 1212.0-8.0*smoothstep(173.0,211.0,p.y)-10.0*smoothstep(215.0,249.0,p.y);
        float vines = band(p.x,1125.0,edge,5.0)*band(p.y,150.0,263.0,6.0);
        float shadow = band(p.x,1220.0,1250.5,4.0)*band(p.y,201.0,281.0,14.0);
        COLOR.rgb = mix(COLOR.rgb,moving,cast_shadow ? shadow : leaf*vines);
    }
    vec2 q = (p-vec2(910.0,473.3))/vec2(273.5,64.7);
    float wood = 1.0-smoothstep(0.922,0.995,dot(q,q));
    wood *= smoothstep(668.0,672.0,p.x-0.176*(p.y-451.0));
    wood *= 1.0-smoothstep(1135.0,1139.0,p.x+0.218*(p.y-452.0));
    if (wood>0.0) {
        vec2 dishes = ceramic(p,vec2(750.8,462.7),vec2(38.0,9.4),34.5,false)
                    + ceramic(p,vec2(835.3,405.3),vec2(28.5,6.2),23.0,false)
                    + ceramic(p,vec2(1027.0,460.6),vec2(37.0,8.7),34.0,false)
                    + ceramic(p,vec2(811.6,463.0),vec2(19.0,5.6),38.8,true)
                    + ceramic(p,vec2(881.3,397.2),vec2(14.0,4.4),31.0,true)
                    + ceramic(p,vec2(1087.1,450.5),vec2(18.1,5.3),40.1,true);
        float vase = max(1.0-smoothstep(22.0,24.0,length(p-vec2(926.5,443.5))),
                         band(p.x,917.5,935.0,1.4)*(1.0-smoothstep(424.0,431.0,p.y)));

        // A single soft strip of evening sunlight widens towards the near edge.
        float depth = p.y+dishes.y-473.3;
        float across = (p.x-897.0-2.95*depth)/(1.0+0.0026*depth);
        float center = 106.0*sin(TAU*scene_phase-0.24);
        float sunlight = band(across-center,-76.0,76.0,46.0);

        // Preserve painted contact shadows and the grain of the varnish.
        vec3 c = COLOR.rgb;
        float exposed = smoothstep(0.58,0.95,c.r)*smoothstep(0.26,0.56,c.g);
        float surface = wood*exposed*(1.0-0.62*dishes.x)*(1.0-vase);
        vec3 shade = c*vec3(0.92,0.902,0.935);
        vec3 warm = c+min((vec3(1.0)-c)*vec3(0.35,0.28,0.11),vec3(0.075,0.09,0.057));
        COLOR.rgb = mix(c,mix(shade,warm,sunlight),surface);
    }
    // Mouth position, plume height and a different rhythm for each drink.
    // The three envelopes are disjoint, so only evaluate the nearest one.
    if (p.y>333.0 && p.y<463.0 && p.x>772.0 && p.x<1125.0) {
        vec4 tea = p.x<850.0 ? vec4(811.6,463.0,86.0,0.66)
                 : (p.x<985.0 ? vec4(881.3,397.2,64.0,4.12)
                              : vec4(1087.1,450.5,82.0,2.56));
        float h = (tea.y-p.y)/tea.z;
        float x = (p.x-tea.x)/tea.z;
        if (h>0.0 && h<1.0 && abs(x)<0.44) {
            float t = TAU*detail_phase;
            float rate = 11.0+floor(0.8*tea.w);
            float rise = 10.0*h-rate*t+tea.w;
            float eddy = 16.0*h-(rate+6.0)*t+2.1*tea.w;
            // A shared draft carries the two wisps apart as the steam cools.
            float driftX = h*(0.075*sin(2.0*t-2.5*h)+0.046*sin(3.0*t+tea.w-1.3*h));
            float dx = x-driftX-(0.012+0.083*h)*sin(rise+0.43*sin(eddy));
            float width = 0.034+0.064*h+0.010*cos(eddy);
            float core = (dx-0.051*h*cos(eddy))/width;
            float curl = (dx+0.106*h*sin(rise+1.29))/(0.82*width);
            float steam = 0.61*exp2(-1.2*core*core)+0.39*exp2(-1.7*curl*curl);
            steam *= 0.82+0.18*sin(eddy+13.0*dx+0.65*cos(rise));
            steam *= smoothstep(0.0,0.065,h)*(1.0-smoothstep(0.18,1.0,h));
            steam *= 1.0-smoothstep(0.34,0.44,abs(x));
            COLOR.rgb = mix(COLOR.rgb,vec3(1.0,0.97,0.91),0.37*steam);
        }
    }
}
