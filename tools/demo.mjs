// Render a schematic to avoid including any real desktop or document content.
import { execFileSync } from 'node:child_process'
import { mkdirSync } from 'node:fs'
mkdirSync('build/demo', {recursive:true})
const ease = t => { t=Math.min(1,Math.max(0,t)); return t*t*(3-2*t) }
const rect=(x,y,w,h,r,c)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${c}"/>`
const label=(x,y,c,size,str)=>`<text x="${x}" y="${y}" fill="${c}" font-family="Helvetica Neue,Helvetica,Arial,sans-serif" font-weight="bold" font-size="${size}">${str}</text>`
function panel(x,enabled,t){
    const overview=ease((t-1)*3)-ease((t-2.65)*3)
    const inset=54*(ease((t-2.6)*3) - (enabled?ease((t-3.05)*2):0))
    let w=Math.round((410-inset*2)*(1-overview)+184*overview)
    let h=Math.round(212-101*overview)
    let left=Math.round((410-w)/2-93*overview)
    let top=Math.round(47+56*overview)
    let out=label(0,23,enabled?'#74f3cc':'#e3eafa',20,enabled?'With StageWidth':'Stage Manager alone')
    out+=rect(-4,42,418,222,16,'#335283')
    for(let i=0;i<3;i++)out+=rect(6,80+52*i,40,37,6,['#82b5fb','#58dbbe','#fac578'][i])
    out+=`<g opacity="${overview.toFixed(2)}">`+rect(215,92,177,122,8,'#a4edd9')+rect(230,110,111,12,5,'#3f9995')+rect(230,134,145,60,5,'#7ed2bb')+'</g>'
    out+=rect(left,top,w,h,9,'#f2f6ff')+rect(left+10,top+9,8,8,4,'#ff815e')+rect(left+23,top+9,8,8,4,'#f6c349')+rect(left+36,top+9,8,8,4,'#36c995')
    out+=rect(left+52,top+7,w-62,12,5,'#d7e3f2')+rect(left+11,top+28,w-22,h-39,6,'#dde8ff')
    out+=rect(left+24,top+42,Math.round(w*.36),9,4,'#407edd')
    for(let i=0;i<3;i++)out+=rect(left+24,top+59+13*i,w-48-i*20,5,2,'#9bb6df')
    if(h>145) out+=rect(left+24,top+105,w-48,h-127,6,'#bcd6ff')
    return `<g transform="translate(${x},17)">${out}</g>`
}
for(let i=0;i<96;i++){
    const t=i/16
    let svg='<svg xmlns="http://www.w3.org/2000/svg" width="920" height="348">'+rect(0,0,920,348,22,'#111f3d')
    svg+=panel(32,false,t)+panel(478,true,t)
    svg+=label(29,323,'#bdd6f5',18,t<1?'1   Start with a full-width window':t<2.8?'2   Switch windows in Mission Control':'3   Return to the original window')
    svg+=label(761,323,'#788fb9',14,'ILLUSTRATION')+'</svg>'
    execFileSync('rsvg-convert',['-o','build/demo/'+String(i).padStart(3,'0')+'.png'],{input:svg})
}
execFileSync('ffmpeg',['-loglevel','error','-y','-framerate','16','-i','build/demo/%03d.png','-filter_complex','split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=none','-loop','0','docs/demo.gif'])
