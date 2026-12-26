// SPDX-License-Identifier: Apache-2.0
shader_type canvas_item;
render_mode unshaded;
#include "common.gdshaderinc"

// A moving strip of the original painting. Overlap the ends at the same
// elevation, keeping both samples travelling in the same direction.
vec3 landscape_strip(sampler2D art, float x, float y, float slope, float left,
                     float span, float overlap, float turns) {
    float u = mod(x + span*turns,span);
    vec2 pt = vec2(left+u,y+slope*(u-0.5*(span+overlap)));
    vec3 paint = texture(art,pt/CANVAS).rgb;
    if (u < overlap) {
        vec2 next = pt+vec2(span,span*slope);
        paint = mix(texture(art,next/CANVAS).rgb,paint,smoothstep(0.0,overlap,u));
    }
    return paint;
}

// The large tree ends at the left jamb. Complete its outer crown with
// the left-facing branches of the smaller tree at the other end of the pane.
vec3 snow_tree(sampler2D art, vec3 bg, vec2 local, float size) {
    vec2 t = local/size+vec2(510.0,445.0);
    if (t.y>163.0 && t.y<453.0 && t.x>352.0 && t.x<638.0) {
        float trunk = 509.0 + 0.072*(445.0-t.y);
        vec2 b = vec2(968.0+0.69*(t.x-trunk),403.0+0.50*(t.y-445.0));
        float edge = b.y-290.0-1.06*abs(b.x-974.0);
        if (edge > -6.0 && b.x<976.0 && b.y<405.0) {
            vec3 left = texture(art,b/CANVAS).rgb;
            float mask = smoothstep(-6.0,15.0,edge)*smoothstep(861.0,897.0,b.x)*
                (1.0-smoothstep(963.0,976.0,b.x))*(1.0-smoothstep(400.0,405.0,b.y));
            bg = mix(bg,left,mask);
        }
        if (t.x>484.0) {
            vec3 right = texture(art,t/CANVAS).rgb;
            // Integrate the fine twigs over the camera's exposure. This is
            // most visible on the small, fast trees crossing the window.
            vec2 blur = vec2(0.46/size,0.12)/CANVAS;
            right = 0.50*right+0.25*(texture(art,t/CANVAS+blur).rgb+
                                     texture(art,t/CANVAS-blur).rgb);
            float crown = t.y-169.0-1.12*abs(t.x-526.0);
            float end = 633.0-0.24*max(t.y-331.0,0.0);
            float mask = smoothstep(484.0,503.0,t.x)*smoothstep(-5.0,23.0,crown)*
                (1.0-smoothstep(end-32.0,end,t.x))*(1.0-smoothstep(443.0,453.0,t.y));
            // Keep the snow and ink of the fine twigs over the passing hills.
            float detail = smoothstep(0.025,0.10,abs(right.g-0.747));
            mask *= mix(0.28,1.0,max(detail,smoothstep(298.0,354.0,t.y)));
            bg = mix(bg,right,mask);
        }
    }
    return bg;
}

float train_snow(vec2 p) {
    vec3 r;
    vec2 d = drift(p,33.0,vec2(-16.0,12.0),7.3,r);
    d.x += 0.74*d.y;
    float a = (0.18+0.33*r.z)*oval(d,vec2(0.84,1.2)*(0.8+0.57*r.y));
    d = drift(p,60.0,vec2(-24.0,15.0),11.7,r);
    d.x += 1.14*d.y;
    a += (0.32+0.47*r.x)*oval(d,vec2(1.33,1.8)*(0.72+0.66*r.y));
    d = drift(p,119.0,vec2(-24.0,14.0),18.3,r);
    d.x += 1.55*d.y;
    return min(1.0,a+(0.20+0.54*r.z)*oval(d,vec2(2.6,2.7)*(0.74+0.74*r.x)));
}

void fragment() {
    float scene_phase = fract(phase);
    float accent_phase = fract(phase);
    float detail_phase = fract(phase);
    vec2 p = UV*CANVAS;
    vec3 base = COLOR.rgb;
    float corner = 1.0-smoothstep(483.0,488.0,p.x);
    float upper = 14.0+0.348*(p.x-485.0)+4.0*corner;
    float lower = 467.1-0.126*(p.x-490.0)-3.6*corner;
    float pane = band(p.x,483.6,1005.3,0.85)*band(p.y,upper,lower,1.05);
    float rear = band(p.x,1074.2,1142.2,0.86)*band(p.y,220.0+0.346*(p.x-1074.0),324.0,1.05);
    rear += (band(p.x,1182.2,1193.7,0.78)+band(p.x,1204.1,1216.6,0.78))*
        band(p.y,257.0+0.352*(p.x-1182.0),319.3,1.15);
    rear += band(p.x,1242.4,1260.8,0.78)*band(p.y,280.0+0.36*(p.x-1242.0),319.3,1.0);
    float glass = pane+rear;
    if (glass>0.0) {
        // Preserve warm ceiling reflections, seat silhouette and the ribbon.
        float cool = smoothstep(0.043,0.096,base.b-base.r);
        bool reflection = p.x>635.0 && abs(p.y-0.320*p.x+111.0)<15.0;
        if (reflection || p.y>437.0 || (p.x>973.0 && p.y>326.0)) {
            glass *= cool;
        }
        float depth = max(p.x-1006.0,0.0);
        vec2 q = vec2(p.x+0.0026*depth*depth,321.0+(p.y-321.0)*(1.0+0.0052*depth));
        float offset = clamp(q.x-766.0,-250.0,235.0);
        float ridge = q.y-0.117*offset;
        vec3 c = base;
        if (ridge>165.0 && q.y<273.0) {
            vec3 peaks = landscape_strip(TEXTURE,(q.x-611.0)/1.25,ridge,0.143,611.0,252.0,64.0,scene_phase);
            c = mix(c,peaks,smoothstep(165.0,185.0,ridge));
        }
        if (q.y>208.0 && q.y<341.0) {
            float slope = 1.0-smoothstep(253.0,336.0,q.y);
            float y = q.y-0.052*offset*slope;
            vec3 woods = landscape_strip(TEXTURE,(q.x-655.0)/1.18,y,0.161*slope,630.0,244.0,55.0,2.0*scene_phase);
            c = mix(c,woods,smoothstep(222.0,258.0,y));
        }
        if (q.y>332.0) {
            float y = 332.0+0.77*(q.y-332.0);
            vec3 field = landscape_strip(TEXTURE,(q.x-694.0)/2.12,min(y,415.0),0.0,697.0,129.0,42.0,3.0*scene_phase);
            c = mix(c,field,smoothstep(332.0,340.0,q.y));
            if (q.y>408.0) {
                vec3 bank = landscape_strip(TEXTURE,(q.x-560.0)/1.52,393.0+0.73*(q.y-408.0),0.0,553.0,104.0,30.0,7.0*scene_phase);
                c = mix(c,bank,smoothstep(408.0,437.0,q.y));
            }
        }
        // Only two trees in the full 24-second track, spaced further apart
        // than the width of the main window so the valley stays in view.
        float lane = mod(q.x-517.0+scene_phase*1416.0+180.0,1416.0)-180.0;
        if (q.y>190.0) {
            c = snow_tree(TEXTURE,c,vec2(lane,q.y-445.0),0.87);
            c = snow_tree(TEXTURE,c,vec2(lane-646.0,q.y-433.0),0.53);
        }
        c = mix(c,vec3(1.0,0.994,1.0),train_snow(q));
        c *= 1.0-0.065*rear;
        COLOR.rgb = mix(base,c,glass);
    }

    // Trace the small parcels in the original painting's pixel coordinates.
    if (p.x>619.0 && p.x<780.0 && p.y>439.0 && p.y<489.0) {
        vec2 g = UV*vec2(1672.0,941.0);
        float x = g.x;
        float y = g.y;
        float ivory_top = max(594.7-0.146*(x-812.0),583.5+0.293*(x-890.0));
        float ivory_edge = 606.2+min(0.287*(x-851.0),-0.151*(x-851.0));
        float ivory_base = 635.8+min(0.320*(x-851.0),-0.178*(x-851.0));
        float ivory = band(x,812.0,929.0,0.85)*band(y,ivory_top,ivory_base,0.78);
        float rose_top = max(585.0-0.121*(x-919.0),577.4+0.173*(x-982.0));
        float rose_edge = 592.5+min(0.225*(x-951.0),-0.145*(x-951.0));
        float rose_base = 618.4+min(0.27*(x-951.0),-0.163*(x-951.0));
        float rose = band(x,919.4,1015.4,0.75)*band(y,rose_top,rose_base,0.78)*(1.0-ivory);

        // Keep the holes in the bow transparent. Satin returns a narrower
        // highlight than paper, and the front parcel occludes the rose lid.
        float gold = smoothstep(0.19,0.325,base.r-base.b);
        float bow = gold*band(x,848.2,889.0,0.9)*band(y,578.0,594.0,0.8);
        float edge = mix(rose_edge,ivory_edge,max(ivory,bow));
        float lid = 1.0-smoothstep(edge-1.0,edge+1.0,y);
        float ribbon = max(bow,ivory*mix(band(x,827.7,831.7,0.82)+
            band(x,889.6,895.4,0.9),gold,lid));
        float face = max(ivory,bow)+rose;
        float side = mix(951.0,851.0,ivory);
        float paper = face*mix(0.85-0.31*smoothstep(side-0.8,side+0.8,x),1.0,lid);

        // A passing pool of light folds over the lid edge and travels left.
        float ray = x-0.55*min(y-edge,0.0)+0.16*max(y-edge,0.0);
        float d = mod(ray-952.0+960.0*accent_phase+160.0,320.0)-160.0;
        float wash = exp2(-d*d/944.0);
        float shine = exp2(-d*d/155.0);
        vec3 light = vec3(0.137,0.094,0.056)*paper*wash+
                     vec3(0.237,0.188,0.108)*ribbon*shine;
        COLOR.rgb = min(vec3(1.0),COLOR.rgb+light*(0.52+0.48*base.r));
    }

    // Passing branch shadows are confined to the red upholstery. The white
    // headrest covers, the sill and the foreground armrest interrupt the light.
    if (p.x>840.0 && p.y>340.0 && p.y<644.0) {
        float join_y = 534.0+0.133*(p.x-954.0);
        float rise = p.y-join_y;
        float left_edge = max(954.0,970.4-0.209*(p.y-450.0));
        float back = smoothstep(left_edge,left_edge+2.5,p.x)*smoothstep(342.0,371.0,p.y)*
            (1.0-smoothstep(-1.0,2.0,rise));
        float seat_top = max(join_y,534.0-0.218*(p.x-954.0));
        float seat = smoothstep(841.0,857.0,p.x)*smoothstep(seat_top,seat_top+2.4,p.y)*
            (1.0-smoothstep(581.0,610.0,p.y-0.132*(p.x-967.0)));
        float arm = smoothstep(1176.0,1180.0,p.x)*smoothstep(518.0,524.0,p.y+0.40*(p.x-1180.0));
        float velvet = max(back,seat)*(1.0-arm)*smoothstep(0.074,0.17,base.r-base.g)*
            (1.0-smoothstep(0.405,0.49,base.g));
        if (velvet>0.0) {
            // Project onto the reclined back, then across the cushion. Its
            // padded edges bend the silhouette near the centre seam.
            float seam = p.x-1091.0+0.16*min(p.y-552.0,0.0)+2.96*max(p.y-552.0,0.0);
            float pad = exp2(-0.0026*seam*seam);
            float x = p.x-0.27*min(rise,0.0)+0.98*clamp(rise,0.0,48.0)+8.0*pad;
            float y = min(rise,0.0)+1.53*max(rise,0.0);
            // Three irregularly spaced thickets. Wrap only in the clearings.
            float track = x-1200.0+3504.0*detail_phase+584.0;
            float group = mod(floor(track/1168.0),3.0);
            vec3 r = seed3(vec2(group,7.7));
            float u = mod(track,1168.0)-584.0+(r.x-0.5)*220.0*step(0.5,group);
            if (abs(u)<255.0) {
                float haze = softNoise(vec2(u*0.039,y*0.032)+17.0*r.yz);
                u += (haze-0.5)*10.0;
                float fork = max(25.0-y,0.0);
                float a = u+(0.34+0.18*r.y)*fork;
                float b = u-(0.57+0.18*r.z)*max(fork-41.0,0.0);
                float limbs = 0.79*exp2(-u*u/294.0)+smoothstep(11.0,63.0,fork)*
                    (0.54*exp2(-a*a/152.0)+0.44*exp2(-b*b/119.0));
                float shade = min(1.0,limbs+(0.13+0.43*haze)*exp2(-u*u/6200.0));
                float sun = 0.36+0.64*smoothstep(0.29,0.68,base.r);
                COLOR.rgb *= vec3(1.0)-vec3(0.14,0.146,0.087)*velvet*sun*shade;
            }
        }
    }
}
