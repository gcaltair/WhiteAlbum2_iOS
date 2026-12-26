// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"
#include "snow.gdshaderinc"

// Separate the warm reflection from the cooler paving and dark stone joints.
float lamplight(vec3 c, float depth) {
    float warm = c.r-c.b+mix(0.20,0.075,depth);
    return max(warm,0.0)*smoothstep(0.38,0.65,c.r);
}

void fragment() {
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec2 p = UV*CANVAS;
    // Look through the circular stone arch. The jamb is in front of the snow.
    float h = max(323.0-p.y,0.0);
    float edge = max(536.0,866.6-sqrt(max(118220.0-h*h,0.0)));
    float street = smoothstep(edge+0.5,edge+4.0,p.x);
    if (street>0.0) {
        vec3 c = COLOR.rgb;
        if (p.y<408.0 && p.x<1080.0) {
            // Remove bright painted flakes only between two patches of blue sky.
            vec2 offset = vec2(4.6,0.0)/CANVAS;
            vec3 l = texture(TEXTURE,UV-offset).rgb;
            vec3 r = texture(TEXTURE,UV+offset).rgb;
            float sky = smoothstep(0.18,0.26,min(l.b-l.r,r.b-r.r));
            float speck = smoothstep(0.026,0.102,c.r-max(l.r,r.r));
            c = mix(c,(l+r)*0.5,sky*speck*smoothstep(0.08,0.16,c.b-c.r));
        }

        // Only the luminous panes inside the rose window transmit the light.
        // Leave the stone rim and the dark lines between the panes untouched.
        vec2 rose = p-vec2(884.5,379.0);
        if (dot(rose,rose)<900.0) {
            float glass = (1.0-smoothstep(27.0,30.0,length(rose)))*
                          smoothstep(0.46,0.69,c.g)*smoothstep(0.53,0.71,c.r);
            float angle = TAU*accent_phase;
            float light = 0.78*sin(3.0*angle-0.86)+0.22*sin(4.0*angle-1.18);
            c += vec3(1.0,0.81,0.40)*0.15*glass*light;
        }

        // Follow the two painted strings under the eaves. Each hanging strand
        // shares one brightness, with the lower string trailing the upper.
        if (p.x>1027.0 && p.y<421.0) {
            float u = p.x-1030.0;
            float v = p.x-1150.0;
            float upper = band(p.y+0.935*u,283.0-0.019*u,311.0+0.034*u,2.5);
            float lower = band(p.y+0.49*v,384.0,415.0+0.052*v,2.5)*smoothstep(-1.0,2.0,v);
            float bulbs = max(upper,lower)*smoothstep(0.66,0.94,c.r)*smoothstep(0.44,0.76,c.g);
            float sweep = cos(TAU*4.0*detail_phase-0.042*u-(lower>0.0 ? 1.45 : 0.0));
            c += vec3(0.93,0.88,0.68)*bulbs*(0.135*sweep-0.035);
        }

        if (p.y>526.0) {
            // Beyond the tracks, a thin strip of water mirrors the cathedral.
            // Closer pools flank the footprints and end below the doorstep.
            float square = band(p.x,664.0,1045.0,8.0)*band(p.y,530.0,558.0,4.0);
            float lanes = max(band(p.x,645.0,715.0,11.0),band(p.x,988.0,1061.0,10.0));
            float sides = lanes*band(p.y,591.0,695.0,12.0);
            float sill = 596.0+0.44*(p.x-1054.0);
            float porch = band(p.x,1111.0,1178.0,16.0)*band(p.y,636.0,706.0,10.0);
            float pool = max(square,max(sides,porch)*smoothstep(sill,sill+11.0,p.y));
            float wet = pool*smoothstep(0.33,0.58,c.r);
            if (wet>0.0) {
                float a = TAU*scene_phase;
                // The apparent wavelength grows towards the viewer.
                float z = p.y-526.0;
                float depth = smoothstep(0.0,102.0,z);
                float y = z/(1.0+0.0046*z);
                float crest = 1.30*y-0.048*p.x-6.0*a+0.62*sin(0.078*p.x+3.0*a);
                float crosswave = sin(1.94*y+0.083*p.x-9.0*a);
                vec2 bend = vec2(2.15*sin(crest)+0.92*crosswave,0.47*cos(crest)+0.19*crosswave);
                vec3 sample_color = texture(TEXTURE,UV+bend*(1.0+0.47*depth)/CANVAS).rgb;
                float reflected = lamplight(sample_color,depth)*(1.0+0.12*cos(crest));
                float change = reflected-lamplight(c,depth);
                c += vec3(0.73,0.44,0.055)*wet*change;
            }
        }

        float snow = flurry(p,-1.0,1.23)*(0.55-0.22*smoothstep(510.0,714.0,p.y));
        COLOR.rgb = mix(COLOR.rgb,mix(c,vec3(0.87,0.92,1.0),snow),street);
    }
}
