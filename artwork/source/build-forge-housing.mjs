/*
 * Wyrmwork original Iron Wyrm housing. No game assets or screenshots.
 * Half shell mirrored at the centre, with 2x logical pixel density.
 * Deterministic 32-bit straight-alpha TGA, top-left origin.
 */
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
const root = path.resolve(import.meta.dirname, '../..');
const dst = path.join(root, 'addon/Wyrmwork/Textures');
const previews = path.join(root, 'artwork/previews');
const W=512,H=512,U=350,V=320;
const clamp=(v,l=0,h=1)=>Math.min(h,Math.max(l,v));
const byte=v=>Math.round(clamp(v,0,255));
const ease=t=>{t=clamp(t);return t*t*(3-2*t);};
const smooth=(a,b,x)=>ease((x-a)/(b-a));
const noise=(x,y)=>{
  const n=Math.sin(Math.floor(x*3)*127.1+Math.floor(y*3)*311.7)*43758.5453;
  return (n-Math.floor(n)-.5)*12+Math.sin(y*17+x*.12)*3+Math.sin(x*.65+y*.19)*2;
};
const distance=(x,y,ax,ay,bx,by)=>{
  const t=clamp(((x-ax)*(bx-ax)+(y-ay)*(by-ay))/((bx-ax)**2+(by-ay)**2));
  return Math.hypot(x-ax-t*(bx-ax),y-ay-t*(by-ay));
};
// Full symmetrical silhouette, not a boxed rectangle. Low shoulders, clipped
// corners, stepped sides and a broad base that visually joins the dragon ledge.
const outline=[[175,2],[57,2],[31,8],[12,21],[4,37],[4,117],[11,132],
    [31,147],[53,155],[175,158],[297,155],[319,147],[339,132],
    [346,117],[346,37],[338,21],[319,8],[293,2]];
function signed(x,y){
  let inside=false,d=999;
  for(let i=0,j=outline.length-1;i<outline.length;j=i++){
    const [ax,ay]=outline[j],[bx,by]=outline[i];
    d=Math.min(d,distance(x,y,ax,ay,bx,by));
    if((ay>y)!=(by>y) && x<(bx-ax)*(y-ay)/(by-ay)+ax)inside=!inside;
  }
  return inside?d:-d;
}
const steel=Buffer.alloc(W*H*4),accent=Buffer.alloc(W*H*4);
const studs=[[38,19],[15,45],[16,112],[42,140],[83,146]];
for(let j=0;j<V;j++)for(let i=0;i<U+4;i++){
  // Four padding texels repeat the middle edge for linear filtering.
  const x=(Math.min(i,U-1)+.5)/2,y=(j+.5)/2,k=(j*W+i)*4;
  const d=signed(x,y),g=noise(x,y);
  const a=smooth(-1.5,0.5,d);
  if(!a)continue;
  const light=(y<50?19:y>115?-11:4)+8*Math.sin(x*.025);
  let v=27+g*.35,alpha=a*.94,c=0;
  if(d<1.6){v=21+g*.2;alpha=a;}
  else if(d<3.6){v=151+light+g;alpha=a;}
  else if(d<6.7){v=71+light+g;alpha=a;}
  else if(d<8.5){v=37+g*.4;alpha=a;}
  else if(d<10.0){v=105+light+g;alpha=a;c=.67;}
  else if(d<11.8){v=17+g*.3;alpha=a;}
  else{
    // Charcoal inner face, a restrained light reflection at the edges,
    // a darker lower recess, hand-hammered fine grain, no fake button slots.
    v=31+9*Math.exp(-(((y-28)/50)**2))+10*Math.exp(-(((d-12)/9)**2))+g*.45;
    alpha=a*.91;
    const seam=distance(x,y,30,122,56,145);
    if(seam<.65 && d>14){v=64;c=.17;}
    const etched=distance(x,y,19,51,19,105);
    if(etched<.6 && d>13){v=58;}
  }
  for(const [sx,sy] of studs){
    const r=Math.hypot(x-sx,y-sy);
    if(r<3.8){
      alpha=a;v=r>3.1?21:r>2.25?105+light:70+25*(sy-y);
      if(r<1.35)c=.56;
    }
  }
  steel[k]=steel[k+1]=steel[k+2]=byte(v);steel[k+3]=byte(alpha*255);
  accent[k]=accent[k+1]=accent[k+2]=255;accent[k+3]=byte(c*a*255);
}
function tga(name,rgba){
  const head=Buffer.alloc(18);head[2]=2;head.writeUInt16LE(W,12);head.writeUInt16LE(H,14);
  head[16]=32;head[17]=0x28;
  // All art is grayscale so RGB = BGR.
  const p=path.join(dst,name+'.tga');fs.writeFileSync(p,Buffer.concat([head,rgba]));
  const check=execFileSync('magick',[p,'-alpha','on','-colorspace','sRGB','-depth','8','rgba:-'],
    {maxBuffer:2*1024*1024});
  for(let i=0;i<rgba.length;i+=4) if(check[i+3]!==rgba[i+3]||(rgba[i+3]&&check[i]!==rgba[i]))
    throw Error(name+' decode mismatch '+i);
}
tga('crossbar-housing-steel',steel);
tga('crossbar-housing-accent',accent);
const out=Buffer.alloc(700*320*4);
for(let y=0;y<320;y++)for(let x=0;x<700;x++){
  const i=(y*W+Math.min(x,699-x))*4,j=(y*700+x)*4;
  const sa=steel[i+3]/255,aa=accent[i+3]/255,oa=aa+sa*(1-aa);
  for(let c=0;c<3;c++)out[j+c]=oa?byte((steel[i]*[204,192,175][c]/255*sa*(1-aa)+[224,145,72][c]*aa)/oa):0;
  out[j+3]=byte(oa*255);
}
execFileSync('magick',['-size','700x320','-depth','8','rgba:-',path.join(previews,'forge-housing.png')],{input:out});
console.log('Housing pair: 512x512, 350x320 used, mirrored, 4px centre-edge padding; TGA roundtrip OK.');

// Matching foundation, with identical 48px end slices and 38 used rows
// to preserve the established ledge geometry and avoid the swing timers.
function ledge(){
  const w=512,h=64,usedH=38;
  const s=Buffer.alloc(w*h*4),a=Buffer.alloc(w*h*4);
  for(let py=0;py<usedH;py++)for(let px=0;px<w;px++){
    const x=(px+.5)/2,y=(py+.5)/2,i=(py*w+px)*4;
    const end=Math.min(x,256-x);
    const inset=Math.max(0,7-end);
    if(y<inset*.65||y>19-inset*.85)continue;
    let v=43+noise(x,y)*.65,c=0;
    if(y<1.1)v=21;
    else if(y<3.0)v=153+noise(x,y);
    else if(y<5.4)v=84+noise(x,y);
    else if(y<6.6){v=109;c=.83;}
    else if(y<12.5)v=47+noise(x,y);
    else if(y<16.2)v=70+noise(x,y);
    else if(y<17.5)v=112+noise(x,y);
    else v=25;
    if(end<22&&Math.hypot(end-14,y-10)<2){v=140;c=.45;}
    s[i]=s[i+1]=s[i+2]=byte(v);s[i+3]=255;
    a[i]=a[i+1]=a[i+2]=255;a[i+3]=byte(c*255);
  }
  for(const [kind,data] of [['steel',s],['accent',a]]){
    const header=Buffer.alloc(18);header[2]=2;header.writeUInt16LE(w,12);
    header.writeUInt16LE(h,14);header[16]=32;header[17]=0x28;
    const file=path.join(dst,'crossbar-ledge-'+kind+'.tga');
    fs.writeFileSync(file,Buffer.concat([header,data]));
    const check=execFileSync('magick',[file,'-alpha','on','-colorspace','sRGB','-depth','8','rgba:-']);
    for(let i=0;i<data.length;i+=4) if(check[i+3]!==data[i+3]||(data[i+3]&&check[i]!==data[i]))
      throw Error('ledge decode mismatch '+i);
  }
}
ledge();
