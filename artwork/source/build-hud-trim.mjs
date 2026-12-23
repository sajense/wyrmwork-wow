/*
 * Original Wyrmwork precision HUD ornamentation, 2026.
 * The native game textures are not used in generating this art.
 * Run: node artwork/source/build-hud-trim.mjs
 * Pixel-exact geometry in UI units, rendered at 2x, uncompressed BGRA TGA.
 */
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
const root = path.resolve(import.meta.dirname, '../..');
const dst = path.join(root, 'addon/Wyrmwork/Textures');
const previews = path.join(root, 'artwork/previews');
fs.mkdirSync(dst, { recursive: true }); fs.mkdirSync(previews, { recursive: true });
const clamp = (x, a=0, b=1) => Math.min(b, Math.max(a, x));
const byte = x => Math.round(clamp(x, 0, 255));
const lerp = (a,b,t) => a+(b-a)*t;
const ease = t => t*t*(3-2*t);
const edge = d => ease(clamp(.5-d*2));
const dist = (x,y,a,b,c,d) => {
  const t=clamp(((x-a)*(c-a)+(y-b)*(d-b))/((c-a)**2+(d-b)**2));
  return Math.hypot(x-a-t*(c-a), y-b-t*(d-b));
};
const grain = (x,y) => {
  const hash = Math.sin(Math.floor(x*2)*127.1+Math.floor(y*2)*311.7)*43758.5453;
  return (hash-Math.floor(hash)-.5)*15+Math.sin(y*17+x*.34)*5;
};
function metal(d, half, x, y, light=0) {
  // Deep shadow, narrow reflected bevel, dark brushed metal core, hammered finish.
  const k = d/half;
  if (k>.98) return 28+grain(x,y)*.3;
  if (k>.72) return 89+light+grain(x,y);
  if (k>.46) return 205+light+grain(x,y);
  return 110+light+grain(x,y)+20*Math.sin(k*5);
}
function rail(x,y,points,half) {
  let d=99;
  for(let i=1;i<points.length;i++)d=Math.min(d,dist(x,y,...points[i-1],...points[i]));
  return {d,half};
}
function unit(x,y) {
  // 232x100 container, portrait centre (54,49); target is mirrored.
  // Leave the entire portrait interior and lower outer badge region clear.
  const dx=x-54,dy=y-49,r=Math.hypot(dx,dy),angle=Math.atan2(dy,dx);
  const badge=dy>12 && dx<10;
  const collarD=Math.abs(r-34),collarHalf=4.0;
  let collarAlpha=badge?0:edge(collarD-collarHalf)*edge(30.5-r);
  let collarV=metal(collarD,collarHalf,x,y,dy<0?4:-23);
  const scale=(angle+Math.PI)/(2*Math.PI)*12,phase=scale-Math.floor(scale);
  if(phase<.12||phase>.88)collarV*=.45;
  if(collarD<1.6)collarV=70+grain(x,y);
  const collarGold=(phase>.28&&phase<.7)?edge(Math.abs(r-35)-.85)*collarAlpha*.86:0;
  const points=[[93,27],[102,23.5],[201,23.5],[215,28.5],[215,73.5],[207,77.5],[99,77.5],[91,74.5]];
  const {d,half}=rail(x,y,points,3.8);
  let v=metal(d,half,x,y, y<44?0:-15);
  if(d<1.9)v=66+grain(x,y);
  const inset=Math.min(dist(x,y,104,23.5,131,23.5),dist(x,y,174,77.5,202,77.5));
  const accent=edge(inset-1.0)*.95;
  const a=edge(d-half);
  if(collarAlpha>a)return [collarV,collarAlpha,collarGold];
  return [v,a,accent*a];
}
function ring(x,y) {
  const dx=x-128,dy=y-128,r=Math.hypot(dx,dy),a=Math.atan2(dy,dx);
  // A darker, heavier band within the existing native rim. Keep r<99 clear.
  const chain=(a+Math.PI)/(2*Math.PI)*16,phase=chain-Math.floor(chain);
  const relief=.35*Math.sin(chain*2*Math.PI);
  const d=Math.abs(r-(103.2+relief)),half=3.8;
  let v=metal(d,half,x,y, -15*dy/Math.max(r,1));
  if(d<2.1)v=67+grain(x,y);
  if(phase<.09 || phase>.91)v*=.4;
  if(Math.abs(r-106.2)<.5 && (phase>.16&&phase<.84))v=127;
  const rivet= Math.hypot((phase-.5)*39,r-103.2);
  if(rivet<1.1)v=179;
  const al=edge(d-half)*edge(99.25-r)*edge(r-107.3);
  const accent=edge(Math.abs(r-102.4)-.85)*edge(Math.abs(phase-.5)-.31)*.92;
  return [v,al,accent*al];
}
function cooldown(x,y) {
  // Holder: 192x26. Inner opening is clear, and label/time are untouched.
  const points=[[6,2.5],[187,2.5],[190,5.5],[190,20.5],[187,23.5],
                [5,23.5],[2,20.5],[2,5.5],[6,2.5]];
  const {d,half}=rail(x,y,points,2.1);
  const a=edge(d-half);
  const accents=Math.min(dist(x,y,8,2.5,26,2.5),dist(x,y,168,23.5,184,23.5));
  return [metal(d,half,x,y,y<13?-3:-24),a,edge(accents-.95)*a*.9];
}
const themes=[
  ['iron-wyrm',[204,192,175],[224,145,72]],
  ['frostforged',[224,238,255],[110,199,255]],
  ['obsidian',[166,166,183],[177,126,235]],
  ['ashen-steel',[246,246,246],null],
];
const stats={};
function tga(name, data, w, h) {
  const head=Buffer.alloc(18); head[2]=2;head.writeUInt16LE(w,12);head.writeUInt16LE(h,14);head[16]=32;head[17]=0x28;
  const bgra=Buffer.alloc(data.length);
  for(let i=0;i<data.length;i+=4){bgra[i]=data[i+2];bgra[i+1]=data[i+1];bgra[i+2]=data[i];bgra[i+3]=data[i+3];}
  const out=Buffer.concat([head,bgra]);
  const filename=path.join(dst,name+'.tga');fs.writeFileSync(filename,out);
  const decoded=execFileSync('magick',[filename,'-alpha','on','-colorspace','sRGB','-depth','8','rgba:-'],{maxBuffer:8*1024*1024});
  for(let i=0;i<data.length;i+=4) if(decoded[i+3]!==data[i+3]||(data[i+3]&&decoded[i]!==data[i]))
    throw Error('TGA decode mismatch '+name+' '+i);
}
function png(filename,data,w,h){execFileSync('magick',['-size',w+'x'+h,'-depth','8','rgba:-',filename],{input:data});}
function item(name,w,h,usedW,usedH,shader) {
  const s=Buffer.alloc(w*h*4),a=Buffer.alloc(w*h*4);
  let minx=w,miny=h,maxx=-1,maxy=-1,count=0;
  for(let py=0;py<h;py++)for(let px=0;px<w;px++){
    const i=4*(py*w+px),x=(px+.5)/2,y=(py+.5)/2;
    const [v,alpha,accent]=px<usedW&&py<usedH?shader(x,y):[0,0,0];
    // Transparent pixels keep neutral RGB, including the antialiased edge.
    s[i]=s[i+1]=s[i+2]=byte(v);s[i+3]=byte(alpha*255);
    a[i]=a[i+1]=a[i+2]=255;a[i+3]=byte(accent*255);
    if(s[i+3]){minx=Math.min(minx,px);miny=Math.min(miny,py);maxx=Math.max(maxx,px);maxy=Math.max(maxy,py);count++;}
    if(name==='minimap-trim' && Math.hypot(x-128,y-128)<99 && (s[i+3]||a[i+3]))throw Error('map not clear');
  }
  tga(name+'-steel',s,w,h);tga(name+'-accent',a,w,h);
  stats[name]={canvas:[w,h],used:[usedW,usedH],alphaBounds:[minx,miny,maxx-minx+1,maxy-miny+1],visiblePixels:count};
  for(const [theme,tint,glow] of themes){
    const out=Buffer.alloc(s.length);
    for(let i=0;i<out.length;i+=4){
      const sa=s[i+3]/255,aa=glow?a[i+3]/255:0,oa=aa+sa*(1-aa);
      for(let c=0;c<3;c++)out[i+c]=oa?byte((s[i+c]*tint[c]/255*sa*(1-aa)+(glow?.[c]??0)*aa)/oa):0;
      out[i+3]=byte(oa*255);
    }
    png(path.join(previews,name+'-'+theme+'.png'),out,w,h);
  }
}
item('unit-trim',512,256,464,200,unit);
item('minimap-trim',512,512,512,512,ring);
item('cooldown-trim',512,64,384,52,cooldown);
fs.writeFileSync(path.join(previews,'hud-trim-qa.json'),JSON.stringify(stats,null,2)+'\n');
console.log(JSON.stringify(stats,null,2));
