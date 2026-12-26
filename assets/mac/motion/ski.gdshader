// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"
#include "snow.gdshaderinc"

// Recess both panes slightly behind the frost, rubber seals and headrests.
float skiPane(vec2 p) {
    if (p.x > 1160.0) {
        float bend = max(140.0-p.y,0.0);
        float pillar = 1192.0-0.055*(p.y-140.0)+0.0135*bend*bend;
        float seat = 187.0+0.0034*(p.x-1240.0)*(p.x-1240.0);
        return smoothstep(0.0,4.0,min(p.x-pillar,min(seat-p.y,p.y-68.5-0.392*(1280.0-p.x))));
    }
    float corner = max(134.0-p.y,0.0);
    float right = 1038.0-0.245*(p.y-131.0)-0.031*corner*corner;
    float left = max(495.0-0.18*p.y,474.0+39.0*smoothstep(234.0,285.0,p.y));
    float roof = 11.0+0.184*(p.x-500.0)+0.05*pow(max(505.0-p.x,0.0),2.0);
    float sill = 331.5-0.044*(p.x-512.0);
    return smoothstep(0.0,5.0,min(min(p.x-left,right-p.x),min(p.y-roof,sill-p.y)));
}

// Lift the four out-of-focus flakes from the painting. Use the neighbouring
// sky or fir branches both as a backing and to recover each flake's opacity.
float skiFlake(sampler2D art, inout vec3 base, vec2 p, vec2 origin, vec2 offset,
               float radius, float passes) {
    vec2 extent = vec2(radius,1.16*radius);
    vec2 d = (p-origin)/extent;
    float patch = 1.0-smoothstep(0.44,1.0,dot(d,d));
    if (patch>0.0) {
        base = mix(base,texture(art,(p+offset)/CANVAS).rgb,patch);
    }
    // Change lanes only above the roof or below the sill.
    float trip = phase*passes+(origin.y+18.0)/370.0;
    float y = 370.0*fract(trip)-18.0;
    float x = 485.0+mod(origin.x-485.0+mod(floor(trip),passes)*179.0,520.0);
    x += 0.29*(origin.y-y)+11.0*sin(phase*TAU*(passes+1.0));
    vec2 rel = p-vec2(x,y);
    d = rel/extent;
    if (dot(d,d)>=1.0) return 0.0;
    vec2 src = (origin+rel)/CANVAS;
    float back = texture(art,src+offset/CANVAS).r;
    float alpha = (texture(art,src).r-back)/max(0.26,1.0-back);
    return clamp(alpha,0.0,0.73)*(1.0-smoothstep(0.35,1.0,dot(d,d)));
}

// The lift runs behind the moving firs. Fill just the five painted seats
// from adjacent snow, keeping the sloping cable and support tower fixed.
float skiLift(sampler2D art, inout vec3 base, vec2 p, float travel) {
    float cable = 211.8+0.283*(p.x-946.5);
    float drop = p.y-cable;
    if (drop < -1.0 || drop > 22.0) return 0.0;
    float patch;
    vec2 backing;
    if (p.x<938.0) {
        patch = max(band(p.x,926.0,933.1,0.9)*band(p.y,215.3,226.2,1.0),
                    band(p.x,929.0,931.0,0.8)*band(p.y,211.8,217.0,1.0));
        backing = vec2(937.0+0.48*(p.x-929.5),p.y);
    } else if (p.x<956.0) {
        patch = max(band(p.x,941.4,952.0,1.0)*band(p.y,218.0,226.1,1.0),
                    band(p.x,942.6,944.3,0.8)*band(p.y,213.4,218.8,0.9));
        backing = vec2(955.4+0.44*(p.x-946.5),p.y+2.5);
    } else if (p.x<973.0) {
        patch = max(band(p.x,959.8,965.5,0.9)*band(p.y,221.0,230.0,0.9),
                    band(p.x,962.8,964.2,0.7)*band(p.y,217.0,223.0,0.7));
        backing = p-vec2(7.0,0.0);
    } else if (p.x<994.0) {
        patch = band(p.x,979.1,990.7,1.1)*band(p.y,224.2,237.9,1.0);
        backing = vec2(p.x,241.0+0.34*(p.y-231.0));
    } else {
        patch = band(p.x,995.2,1006.5,1.4)*band(p.y,230.0,242.5,1.0);
        backing = vec2(992.0+0.32*(p.x-1000.5),243.0+0.3*(p.y-236.0));
    }
    if (patch>0.0) {
        base = mix(base,texture(art,backing/CANVAS).rgb,patch*smoothstep(0.2,1.5,drop));
    }

    // Move the grip along the rope, with the chair hanging vertically.
    // Read the original slats and open gaps from the nearest clear seat.
    float dx = (fract((p.x-929.5)/18.6+5.0*travel+0.5)-0.5)*18.6;
    float dy = drop+0.283*dx;
    float size = 0.93+0.17*smoothstep(920.0,994.0,p.x-dx);
    float hanger = 0.43*band(dx,-0.48,0.48,0.55)*band(dy,0.1,5.9,0.7);
    vec2 q = vec2(0.79*dx,1.12*(dy-5.4))/size;
    float seat = band(q.x,-3.7,3.7,0.65)*band(q.y,-0.1,10.4,0.64);
    if (seat>0.0) {
        vec3 paint = texture(art,(vec2(929.5,215.5)+q)/CANVAS).rgb;
        float ink = dot(vec3(0.50,0.35,0.15),vec3(0.637,0.599,0.81)-paint);
        seat *= clamp(4.0*ink,0.0,0.85);
    }
    float tower = band(p.x,968.5,970.9,0.8)*smoothstep(216.0,219.0,p.y);
    return max(hanger,seat)*(1.0-tower)*band(p.x,911.5,1003.0,6.0);
}

void fragment() {
    vec2 p = UV*CANVAS;
    vec3 c = COLOR.rgb;
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    if (p.x>465.0 && p.y<335.0) {
        float pane = skiPane(p);
        if (pane>0.0) {
            float lift = 0.0;
            if (p.x>905.0 && p.x<1010.0 && p.y>198.0 && p.y<247.0) {
                lift = skiLift(TEXTURE,c,p,detail_phase);
            }
            // A stand of firs passes between the ski slope and the roadside.
            // Reuse the painted evergreen at the edge of the sunset. Each
            // crown stays within its own cell as the strip wraps offscreen.
            float slope = band(p.x,760.0,973.0,26.0)*(1.0-smoothstep(228.0,255.0,p.y));
            if (slope>0.0 && p.y>140.0) {
                float row = (p.x-704.0-360.0*accent_phase)/72.0;
                float tree = mod(floor(row),5.0);
                float height = 94.0+19.0*sin(2.4*tree+0.6);
                float across = (fract(row)-0.5)*72.0+5.0*cos(4.05*tree);
                float u = across*(166.0+16.0*cos(2.0*tree))/height;
                u *= 1.0-2.0*mod(tree,2.0);
                float v = 166.0*(1.0+(p.y-259.0)/height);
                float span = min(37.0,1.3+0.44*max(v,0.0));
                if (v>0.0 && abs(u)<span) {
                    vec3 fir = texture(TEXTURE,(vec2(714.5,63.0)+vec2(u,v))/CANVAS).rgb;
                    float branches = (1.0-smoothstep(0.47,0.65,fir.r))
                                   * (1.0-smoothstep(0.65*span,span,abs(u)));
                    // Keep the nearer light, pole, road and frosted rim in front.
                    float lamp = smoothstep(-0.03,0.065,c.r-c.b)*smoothstep(196.0,219.0,p.y);
                    float pole = band(p.x,782.0,786.0,1.5)*smoothstep(227.0,236.0,p.y);
                    float cover = pane*slope*branches*(1.0-max(lamp,pole));
                    lift *= 1.0-cover;
                    vec3 distant = mix(fir,vec3(0.62,0.55,0.79),0.26);
                    c = mix(c,min(c,distant),0.76*cover);
                }
            }
            c = mix(c,vec3(0.30,0.26,0.40),lift*pane);
            float snow = 0.68*flurry(p,-1.0,1.12);
            snow += skiFlake(TEXTURE,c,p,vec2(501.0,174.5),vec2(16.0,1.0),8.9,6.0);
            snow += skiFlake(TEXTURE,c,p,vec2(544.0,72.5),vec2(-8.0,10.0),6.8,5.0);
            snow += skiFlake(TEXTURE,c,p,vec2(767.0,93.5),vec2(15.0,1.0),8.0,7.0);
            snow += skiFlake(TEXTURE,c,p,vec2(794.0,81.5),vec2(9.0,10.0),6.2,4.0);
            float lamps = oval(p-vec2(594.0,138.0),vec2(76.0,95.0))
                        + oval(p-vec2(804.0,238.0),vec2(40.0,51.0));
            vec3 tint = mix(vec3(0.97,0.92,1.0),vec3(1.0,0.81,0.64),lamps);
            c = mix(c,tint,min(snow*(0.91+0.19*lamps),0.81)*pane);
        }
    }
    float scene_phase = fract(phase);
    if (p.x>600.0 && p.y>200.0) {
        // One streetlamp casts a soft diagonal band across all three surfaces.
        float t = scene_phase;
        float sweep = 324.0+1148.0*fract(4.0*t+0.29+0.029*sin(TAU*t)+0.016*sin(3.0*TAU*t));
        float beam = p.x+0.48*(p.y-555.0)-sweep;
        float light = band(sweep,415.0,1377.0,77.0)*exp2(-0.000068*beam*beam);

        // Follow the headrest and seat back. Seams and recessed panels
        // receive less light, as do the shaded valleys between wool folds.
        float edge = 1120.0+0.0067*pow(max(284.0-p.y,0.0),2.0)
                   - 0.39*max(p.y-293.0,0.0)-23.0*smoothstep(283.0,324.0,p.y);
        float seat = smoothstep(edge,edge+14.0,p.x)*smoothstep(202.0,223.0,p.y)
                   * (1.0-smoothstep(383.0,460.0,p.y));
        float fabric = seat*smoothstep(0.13,0.31,c.r)*(0.038+0.095*c.r);
        float crest = min(516.0+0.0039*(p.x-752.0)*(p.x-752.0),
            456.0-0.203*(p.x-931.0)+0.64*max(914.0-p.x,0.0));
        float hem = 658.0+0.052*(1100.0-p.x)-0.32*max(795.0-p.x,0.0);
        float wool = band(p.x,626.0,1193.0,9.0)*band(p.y,crest+6.0,hem-5.0,6.0);
        float goggles = oval(p-vec2(1062.0,580.0),vec2(97.0,66.0));
        wool *= (1.0-smoothstep(0.16,0.32,goggles))*smoothstep(-0.045,0.09,c.r-c.b);
        float plaid = wool*(0.024+0.18*smoothstep(0.20,0.87,c.r));
        c += AMBER*light*max(fabric,plaid)*(1.0-0.40*c);

        if (p.x>990.0 && p.x<1135.0 && p.y>536.0 && p.y<612.0) {
            // Trace the upper rim and the bridge cutout. Reflected light
            // curves and compresses as it crosses the convex visor.
            float dx = p.x-1050.0;
            float top = 539.0+0.076*dx+0.0049*dx*dx;
            float bottom = 604.0+6.0*smoothstep(1010.0,1060.0,p.x)
                         - 33.0*exp2(-0.0036*(dx+18.0)*(dx+18.0));
            float side = p.x+0.25*(p.y-579.0);
            float lens = band(p.y,top,bottom,1.7)*band(side,
                997.0+0.013*pow(max(567.0-p.y,0.0),2.0),1124.0,1.6);
            vec2 q = p-vec2(1059.0,573.0);
            float scan = (sweep-1067.64)*0.48;
            float arc = q.x+0.35*q.y-scan*(1.0-0.00015*q.y*q.y);
            float sheen = oval(vec2(arc,q.y+6.0),vec2(13.0,35.0));
            c += AMBER*lens*light*(0.021+0.096*sheen);
        }
    }
    COLOR.rgb = c;
}
