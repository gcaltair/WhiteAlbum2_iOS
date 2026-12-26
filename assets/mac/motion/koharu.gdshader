// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"

// Two curls travel up the same plume at slightly different speeds. The soft
// outer layer expands into the cold air as the denser centre breaks apart.
float canSteam(vec2 p, float t) {
    float h = 485.0-p.y;
    float a = TAU*fract(t);
    float billow = 0.082*h-11.0*a+0.75;
    float eddy = 0.138*h-17.0*a+1.65;
    float roll = sin(billow+0.35*sin(eddy));
    float driftX = h*(-0.095+0.058*sin(3.0*a-0.019*h+1.8));
    float x = p.x-840.5-driftX-(1.1+0.102*h)*roll;
    float width = (4.1+0.129*h)*(1.0+0.17*cos(eddy));
    float u = x/width;
    float spread = smoothstep(2.0,54.0,h);
    float nearCurl = u-0.63*spread*sin(eddy+0.2);
    float farCurl = u+0.71*spread*sin(billow-1.2);
    float swirl = sin(0.214*h-25.0*a+0.104*x+0.68*sin(eddy-0.18*x));
    float mist = (0.215+0.022*swirl)*exp2(-0.89*u*u)
               + (0.18+0.056*sin(eddy-0.5))*exp2(-4.9*nearCurl*nearCurl)
               + 0.102*exp2(-3.8*farCurl*farCurl);
    return mist*smoothstep(0.0,5.5,h)*(1.0-smoothstep(22.0,144.0,h));
}

float stationSnow(vec2 p) {
    // Distant snow vanishes behind the bench. Only a few flakes cross the seat.
    vec3 r;
    vec2 d = drift(p,84.0,vec2(-2.0,8.0),3.7,r);
    float back = 1.0-smoothstep(353.0,375.0,p.y+0.073*(p.x-840.0));
    float depth = max(back,smoothstep(875.0,940.0,p.x)*(1.0-smoothstep(423.0,503.0,p.y)));
    float snow = depth*(0.22+0.25*r.z)*oval(d,vec2(1.0,1.3)*(0.8+0.8*r.x));
    d = drift(p,136.0,vec2(-2.0,9.0),6.2,r);
    d.x += 0.21*d.y;
    snow += (0.29+0.33*r.z)*oval(d,vec2(1.73,2.23)*(0.75+0.7*r.x));
    d = drift(p,226.0,vec2(-2.0,9.0),8.7,r);
    return min(1.0,snow+(0.13+0.18*r.z)*oval(d,vec2(2.6+2.1*r.y)));
}

// Each painted bulb has a bright centre and a wider, softer amber halo.
float bulbPulse(vec2 d, float angle) {
    float r2 = dot(d,d);
    return cos(angle)*(0.34*exp2(-0.081*r2)+0.14*exp2(-0.014*r2));
}

void fragment() {
    vec2 p = UV*CANVAS;
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    float scene = smoothstep(485.0,488.0,p.x);
    if (scene>0.0) {
        vec3 c = COLOR.rgb;
        if (p.x<665.0 && p.y<213.0) {
            // Alternate slowly along the existing strands over six or eight seconds.
            float t = TAU*detail_phase;
            float glow = bulbPulse(p-vec2(524.0,32.5),3.0*t+0.15)
                       + bulbPulse(p-vec2(630.1,57.2),4.0*t+3.65)
                       + bulbPulse(p-vec2(507.5,77.4),4.0*t+2.54)
                       + bulbPulse(p-vec2(559.0,118.9),3.0*t+4.31)
                       + bulbPulse(p-vec2(634.2,139.3),3.0*t+1.10)
                       + bulbPulse(p-vec2(521.1,157.5),4.0*t+5.72)
                       + bulbPulse(p-vec2(584.9,180.7),3.0*t+2.98);
            c += AMBER*max(glow,0.0)+c*vec3(0.76,0.86,0.96)*min(glow,0.0);
        }
        // Only the warm reflections on wet paving move. Keep the platform,
        // bench and the blue-grey seams between stones in place.
        if (p.x>928.0 && p.x<1192.0 && p.y>346.0 && p.y<552.0) {
            float lamp = oval(p-vec2(1150.0,461.0),vec2(28.0,96.0));
            float distant = 0.85*oval(p-vec2(1094.0,395.0),vec2(37.0,45.0))
                          + 0.57*oval(p-vec2(981.0,387.0),vec2(58.0,38.0));
            float shore = 429.0+115.0*smoothstep(1086.0,1124.0,p.x);
            float wet = band(p.y,353.0+0.075*(p.x-920.0),shore,6.0)
                      * band(p.x,936.0,1184.0,8.0)*max(lamp,distant);
            float a = TAU*accent_phase;
            float sway = sin(0.047*p.y+0.029*p.x-4.0*a);
            float wave = sin(0.55*p.y+0.059*p.x+7.0*a+0.65*sway);
            float ripple = sin(0.98*p.y-0.056*p.x-10.0*a+0.53*wave);
            vec2 shift = vec2(1.35*sway+1.55*wave+0.74*ripple,0.26*ripple);
            vec3 reflected = texture(TEXTURE,UV+shift/CANVAS).rgb;
            wet *= smoothstep(0.032,0.30,max(c.r-c.b,reflected.r-reflected.b));
            c = mix(c,reflected,0.62*wet);
            c += vec3(1.0,0.73,0.41)*wet*(0.082*wave+0.051*ripple);
        }
        if (p.x>750.0 && p.x<915.0 && p.y>341.0 && p.y<485.0) {
            // Continue the wood under the old painted steam. The three gaps
            // get progressively steeper towards the bottom of the backrest.
            float wood = band(p.x,819.0,857.0,5.0)*smoothstep(373.0,394.0,p.y)
                       *(1.0-smoothstep(479.4,480.8,p.y));
            if (wood>0.0) {
                vec2 along = vec2(-46.0,4.87+0.041*(p.y-400.0));
                vec3 grain = texture(TEXTURE,UV+along/CANVAS).rgb;
                c = mix(c,grain*vec3(0.91,0.95,1.0),wood);
            }
            c = mix(c,vec3(1.0,0.956,0.93),canSteam(p,scene_phase));
        }
        c = mix(c,vec3(0.9,0.93,1.0),stationSnow(p));
        COLOR.rgb = mix(COLOR.rgb,c,scene);
    }
}
