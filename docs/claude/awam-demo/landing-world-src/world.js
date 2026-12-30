const $=s=>document.querySelector(s),RM=matchMedia('(prefers-reduced-motion:reduce)').matches,mix=(a,b,t)=>a+(b-a)*t,cl=(v,a=0,b=1)=>Math.min(b,Math.max(a,v)),sm=t=>t*t*(3-2*t);
/* ---------- the pictures: one real 3D world, four lights, three cameras */
const CAM={W:{p:[-190,130,22],a:[30,1400,205],l:31,hor:.713,ax:.70,m:.700},C:{p:[96,800,9],a:[158,1128,96],l:21,hor:.80,ax:.66,m:.66},H:{p:[150,955,16],a:[190,1128,118],l:24,hor:.9,ax:.6,m:.62}};
for(const k in CAM){const c=CAM[k],s=(a,b)=>a.map((v,i)=>v-b[i]),n=v=>{const l=Math.hypot(...v);return v.map(x=>x/l)},x=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];c.f=n(s(c.a,c.p));c.r=n(x(c.f,[0,0,1]));c.u=x(c.r,c.f)}
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],proj=(c,q)=>{const d=[q[0]-c.p[0],q[1]-c.p[1],q[2]-c.p[2]],z=dot(d,c.f);if(z<8)return null;const D=Math.hypot(...d);return[.5+dot(d,c.r)/z*c.l/36,.5-dot(d,c.u)/z*c.l/36*16/9,Math.pow(cl(220/D),.55)]};
/* ---------- one stop for each part of the original page: camera, light, darkness behind the words, closeness, light lines */
const ST=[['#hero','W','own',0,0,1,'l'],['#pos','W','own',.0,.14,1,'l'],['#seal','C','eve',0,0,1,'l'],['#wing','C','night',.0,.08,.6,'l'],['#keys','W','night',0,.05,.6,'l'],['#move-in','W','morn',0,.02,.7,'l'],['#plans','W','night',0,.10,.55,'l'],['#check','C','night',0,0,.4,'l'],['#end','W','morn',0,.05,1,'l']];
let force=null;const own=()=>{const h=new Date().getHours()+new Date().getMinutes()/60;return h<5.3||h>=19.3?'night':h<9.5?'morn':h<16.3?'noon':'eve'};
const cv=$('#gl'),g=cv.getContext('webgl',{antialias:false,alpha:false,powerPreference:'high-performance'}),fx=$('#fx'),c=fx.getContext('2d');
const VS='attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}';
const FS=`precision highp float;uniform sampler2D A,B,DA,DB;uniform vec2 R,P;uniform float T,M,zA,zB,horA,horB,dA,dB,sA,sB,al,nA,nB;uniform vec4 fA,fB;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
float fb(vec2 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*n(p);p=p*2.03+7.1;a*=.5;}return s;}
float dm(sampler2D D,vec2 q){vec2 e=vec2(.0028,.005);float d=texture2D(D,clamp(q,.001,.999)).r;d=max(d,texture2D(D,clamp(q+vec2(e.x,0.),.001,.999)).r);d=max(d,texture2D(D,clamp(q-vec2(e.x,0.),.001,.999)).r);d=max(d,texture2D(D,clamp(q+vec2(0.,e.y),.001,.999)).r);return max(d,texture2D(D,clamp(q-vec2(0.,e.y),.001,.999)).r);}
vec3 pic(sampler2D I,sampler2D D,vec4 f,float z,float hor,float dk,float side,float nt){
 vec2 px=vec2(gl_FragCoord.x,R.y-gl_FragCoord.y);vec2 q=(px-f.xy)/f.zw;/* 0..1 in the picture */
 vec2 foc=vec2(.62,hor-.06);vec2 s=q;float d=dm(D,q);
 for(int i=0;i<3;i++){s=foc+(q-foc)/(1.+z*(.55+.30*d))+P*vec2(.011,.005)*(d-.30);d=dm(D,s);}
 vec3 m=texture2D(D,clamp(s,.001,.999)).rgb;float w=step(.5,m.g),below=max(0.,s.y-hor);
 float k=1./(below*9.+.05);vec2 wp=vec2((s.x-.5)*k*5.,k*7.);
 float rp=(n(wp*vec2(1.6,2.2)+vec2(T*.35,T*.8))-.5)+.6*(n(wp*vec2(4.,5.)-vec2(T*.5,-T*1.3))-.5);
 vec2 o=w*rp*vec2(.0024,.0055)*(.25+below*6.);vec3 c=texture2D(I,clamp(s+o,.001,.999)).rgb;
 float win=smoothstep(.25,.4,m.b)*(1.-smoothstep(.6,.8,m.b));float L=dot(c,vec3(.3,.6,.1));
 float cell=h(floor(s*vec2(230.,150.)));c*=1.+win*nt*(.07*sin(T*(.3+cell*.9)+cell*40.)-.05);
 float sky=smoothstep(.85,1.,m.b);c+=c*sky*step(.99,nt)*step(.42,L)*.5*sin(T*2.+cell*60.);
 /* breath of mist over the lake, always behind the tower */
 float band=exp(-pow((s.y-hor+.028)/.034,2.));float mi=fb(vec2(s.x*4.-T*.018,s.y*22.+T*.01));mi=smoothstep(.36,.78,mi)*band*(1.-smoothstep(.40,.47,m.r));
 vec3 mc=mix(vec3(.80,.78,.80),vec3(.22,.29,.46),nt);c=mix(c,mc,mi*.42);
 c=mix(c,vec3(1.,.16,.10)*L*1.5,al*win);
 vec2 e=px/R;float sc=0.;if(side<.5)sc=mix(.66+.20*(1.-nt),0.,smoothstep(.12,.64,e.x));else if(side<1.5)sc=.0;else if(side<2.5)sc=.70*smoothstep(.35,.95,e.y);else sc=.45*(1.-smoothstep(.0,.42,e.y));
 if(R.x<R.y*.95)sc=mix(.0,.86,smoothstep(.40,.62,e.y));
 c=mix(c,(c-.5)*1.12+.55,(1.-nt)*.8);c=mix(c,vec3(.016,.036,.085),clamp(sc,0.,1.));c*=1.-dk;
 float out1=max(smoothstep(1.,1.03,q.y),0.);return mix(c,vec3(.012,.022,.05),out1);}
void main(){vec3 a=pic(A,DA,fA,zA,horA,dA,sA,nA);if(M>.001){vec3 b=pic(B,DB,fB,zB,horB,dB,sB,nB);a=mix(a,b,M);}
 a+=(h(gl_FragCoord.xy+fract(T)*91.)-.5)*.014;gl_FragColor=vec4(a,1.);}`;
let U={},prog,W,H,DP,TX={},MD={},ready=0,Q=1.5;
function init(){if(!g)return;const s=(t,x)=>{const o=g.createShader(t);g.shaderSource(o,x);g.compileShader(o);if(!g.getShaderParameter(o,g.COMPILE_STATUS))console.error(g.getShaderInfoLog(o));return o};prog=g.createProgram();g.attachShader(prog,s(g.VERTEX_SHADER,VS));g.attachShader(prog,s(g.FRAGMENT_SHADER,FS));g.linkProgram(prog);g.useProgram(prog);const b=g.createBuffer();g.bindBuffer(g.ARRAY_BUFFER,b);g.bufferData(g.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),g.STATIC_DRAW);g.enableVertexAttribArray(0);g.bindAttribLocation(prog,0,'a');g.vertexAttribPointer(g.getAttribLocation(prog,'a'),2,g.FLOAT,false,0,0);
for(const k of'A B DA DB R P T M zA zB horA horB dA dB sA sB al nA nB fA fB'.split(' '))U[k]=g.getUniformLocation(prog,k);['A','B','DA','DB'].forEach((k,i)=>g.uniform1i(U[k],i));
const im=(k,src,cb)=>{const i=new Image;i.onload=()=>{const t=g.createTexture();g.bindTexture(g.TEXTURE_2D,t);g.texImage2D(g.TEXTURE_2D,0,g.RGB,g.RGB,g.UNSIGNED_BYTE,i);for(const[p,v]of[[g.TEXTURE_WRAP_S,g.CLAMP_TO_EDGE],[g.TEXTURE_WRAP_T,g.CLAMP_TO_EDGE],[g.TEXTURE_MIN_FILTER,g.LINEAR],[g.TEXTURE_MAG_FILTER,g.LINEAR]])g.texParameteri(g.TEXTURE_2D,p,v);TX[k]=t;cb&&cb(i);ready++;if(RM)draw(0)};i.src=src};
for(const k in IMG)im(k,IMG[k]);for(const k in MSK)im('m'+k,MSK[k],i=>{const q=document.createElement('canvas');q.width=480;q.height=270;const x=q.getContext('2d',{willReadFrequently:true});x.drawImage(i,0,0,480,270);MD[k]=x.getImageData(0,0,480,270).data})}
function size(){W=innerWidth;H=innerHeight;DP=Math.min(devicePixelRatio||1,Q);cv.width=W*DP;cv.height=H*DP;const d=Math.min(devicePixelRatio||1,2);fx.width=W*d;fx.height=H*d;c.setTransform(d,0,0,d,0,0);g&&g.viewport(0,0,cv.width,cv.height)}
/* where the picture lies on the screen; on a phone the tower stands in the upper half and the words below it */
const place=(k)=>{const m=CAM[k],po=W<H*.95;let w,h;if(po){h=H*.70;w=h*16/9}else{w=Math.max(W*1.08,H*1.05*16/9);h=w*9/16}const x=po?W*.5-m.ax*w:cl(W*.745-m.ax*w,W-w,0),y=po?0:Math.min(0,Math.max(H-h,H*.80-m.hor*h));return[x,y,w,h]};
let cur=null,pm=[0,0],pt=[0,0],al=0,alT=0;
function goal(){const y=scrollY+H/2,m=ST.map(s=>{const e=$(s[0]);return s.top=e.getBoundingClientRect().top+scrollY,s.h=e.offsetHeight,s});let i=0;while(i<m.length-1&&y>m[i+1].top)i++;/* change of picture happens while the border between two parts crosses the middle of the screen */
let j=i,t=0;const w=H*.42;if(i<m.length-1&&m[i+1].top-y<w){j=i+1;t=.5-.5*(m[i+1].top-y)/w}else if(i>0&&y-m[i].top<w){j=i;i=i-1;t=.5+.5*(y-m[j].top)/w}
const pr=s=>cl((y-s.top+H*.2)/(s.h+H*.4));return{i,j,t:sm(cl(t)),pi:pr(m[i]),pj:pr(m[j]),di:(scrollY-m[i].top)/H,dj:(scrollY-m[j].top)/H}}
const SD={l:0,a:1,b:2,t:3},lit=s=>{const L=s[2]==='own'?(force||own()):s[2];return TX[s[1]+'_'+L]?s[1]+'_'+L:TX[s[1]+'_night']?s[1]+'_night':Object.keys(TX).find(k=>k[0]!=='m')};
let G=null,Z=[0,0];
function draw(T){G=goal();const a=ST[G.i],b=ST[G.j];pm[0]+=(pt[0]-pm[0])*.05;pm[1]+=(pt[1]-pm[1])*.05;al+=(alT-al)*.08;const ka=lit(a),kb=lit(b);if(!g||!ka||!kb)return;const idle=RM?0:Math.sin(T*.09)*.012;Z=[a[4]+G.pi*.10+idle,b[4]+G.pj*.10+idle];
const one=(s,k,X,z,u,pr)=>{const f=place(s[1]),d=DP;g.uniform4f(U['f'+X],f[0]*d,f[1]*d,f[2]*d,f[3]*d);g.uniform1f(U['z'+X],z);g.uniform1f(U['hor'+X],CAM[s[1]].hor);g.uniform1f(U['d'+X],W<H*.95?sm(cl((pr-.12)/.4))*.78:s[3]);g.uniform1f(U['s'+X],SD[s[6]]);g.uniform1f(U['n'+X],/night/.test(k)?1:/eve/.test(k)?.55:0);g.activeTexture(g.TEXTURE0+u);g.bindTexture(g.TEXTURE_2D,TX[k]);g.activeTexture(g.TEXTURE2+u);g.bindTexture(g.TEXTURE_2D,TX['m'+s[1]])};
one(a,ka,'A',Z[0],0,G.di);one(b,kb,'B',Z[1],1,G.dj);g.uniform2f(U.R,cv.width,cv.height);g.uniform2f(U.P,pm[0],pm[1]);g.uniform1f(U.T,T%3600);g.uniform1f(U.M,a===b?0:G.t);g.uniform1f(U.al,al);g.drawArrays(g.TRIANGLES,0,3);
c.clearRect(0,0,W,H);lines(T,a,Z[0],1-G.t,ka);if(a!==b)lines(T,b,Z[1],G.t,kb)}
/* ---------- messages as lines of light: over the lake, through the tower, out past the mountains */
let sd=5;const rn=()=>(sd=(sd*16807)%2147483647)/2147483647,GX=230,GY=1128,LN=Array.from({length:W0()},(_,i)=>{const s=rn()<.62?-1:1;return{x0:s*(260+rn()*1150),y0:330+rn()*420,z0:4+rn()*20,jx:(rn()-.5)*38,zg:14+rn()*54,dx:(rn()-.5)*3800,dz:900+rn()*1300,v:.045+rn()*.045,o:rn(),k:i%4===0?1:0,w:.8+rn()*.9}});
function W0(){return innerWidth<800?30:64}
const cr=(l,t,R)=>{if(R&&t<.62){const v=.07+.93*t/.62;return[96+(GX-96)*v+l.jx*(.35+.65*v),800+(GY-800)*v,27+(l.zg-27)*v]}if(t<.62){const q=t/.62,u=1-q;return[GX+l.jx+l.x0*Math.pow(u,1.9),l.y0+(GY-l.y0)*(1-Math.pow(u,1.25)),l.zg+(l.z0-l.zg)*Math.pow(u,1.4)]}const r=(t-.62)/.38;return[GX+l.jx+l.dx*Math.pow(r,2.2),GY+420*r+7600*Math.pow(r,2.6),l.zg+60*r*r+l.dz*Math.pow(r,2.6)]};
function toS(s,z,q){const m=CAM[s[1]],p=proj(m,q);if(!p)return null;const f=place(s[1]),d=p[2],fo=[.62,m.hor-.06];const x=fo[0]+(p[0]-pm[0]*.011*(d-.3)-fo[0])*(1+z*(.55+.30*d)),y=fo[1]+(p[1]-pm[1]*.005*(d-.3)-fo[1])*(1+z*(.55+.30*d));return[f[0]+x*f[2],f[1]+y*f[3],d,p[0],p[1]]}
const hid=(k,p)=>{const M=MD[k];if(!M||p[3]<0||p[3]>1||p[4]<0||p[4]>1)return false;const i=((p[4]*269|0)*480+(p[3]*479|0))*4;return M[i]/255>p[2]+.018&&M[i+1]<128};
const RG=[['TLS 1.3',.90],['DMARC',.70],['SPF',.51],['DKIM',.34]];
function lines(T,s,z,a,key){const st=s[5]*a;if(a<.02)return;const day=/noon|morn/.test(key);if(st>.02){c.globalCompositeOperation='lighter';c.lineCap='round';for(const l of LN){const h=((T*l.v+l.o)%1.18),n=20,ln=.17;let pv=null;for(let i=0;i<=n;i++){const t=h-ln*(1-i/n);if(t<0||t>(s[0]==='#seal'?.615:1)){pv=null;continue}const w=cr(l,t,s[0]==='#seal'),p=toS(s,z,w);if(!p||hid(s[1],p)){pv=null;continue}if(pv){const lf=(s[6]==='l'&&W>H*.95)?mix(s[0]==='#hero'?.55:.12,1,sm(cl((p[0]/W-.46)/.12))):1,e=i/n,wd=cl(p[2]*2.6,.5,2.6)*l.w,al2=lf*e*e*st*(day?.85:.95)*(t>.8?cl((1-t)/.2):1);c.strokeStyle=l.k?`rgba(255,186,112,${al2})`:`rgba(176,214,255,${al2})`;c.lineWidth=wd;c.beginPath();c.moveTo(pv[0],pv[1]);c.lineTo(p[0],p[1]);c.stroke();
if(w[1]<GY-190&&i%2){const r=toS(s,z,[w[0],w[1],-w[2]]);if(r&&r[1]<H){c.strokeStyle=l.k?`rgba(255,170,90,${al2*.16})`:`rgba(150,195,255,${al2*.16})`;c.lineWidth=1;c.beginPath();c.moveTo(r[0]-9,r[1]);c.lineTo(r[0]+9,r[1]);c.stroke()}}}
pv=p;if(i===n&&!(s[6]==='l'&&s[0]!=='#hero'&&p[0]<W*.5)){const r=cl(p[2]*9,1.5,9);const gr=c.createRadialGradient(p[0],p[1],0,p[0],p[1],r);gr.addColorStop(0,`rgba(255,255,255,${st})`);gr.addColorStop(.3,l.k?`rgba(255,190,110,${st*.5})`:`rgba(170,212,255,${st*.5})`);gr.addColorStop(1,'rgba(0,0,0,0)');c.fillStyle=gr;c.fillRect(p[0]-r,p[1]-r,r*2,r*2)}}}c.globalCompositeOperation='source-over'}
if(s[0]==='#seal')for(let i=0;i<4;i++){const[nm,v]=RG[i],Y=800+(GY-800)*v,X=96+(GX-96)*v,ZZ=27+17*v,R=25+5*v;let fl=0;for(const l of LN){const h=((T*l.v+l.o)%1.18);if(h<1){const w=cr(l,h,1);fl=Math.max(fl,1-Math.abs(w[1]-Y)/60)}}c.beginPath();let ok=1,top=null;for(let k=0;k<=48;k++){const q=k/48*Math.PI*2,p=toS(s,z,[X+Math.cos(q)*R*.926,Y-Math.cos(q)*R*.378,ZZ+Math.sin(q)*R]);if(!p){ok=0;break}k?c.lineTo(p[0],p[1]):c.moveTo(p[0],p[1]);if(k===12)top=p}if(!ok)continue;c.strokeStyle=`rgba(${fl>.1?'255,214,160':'206,228,255'},${a*(.55+.45*cl(fl))})`;c.lineWidth=1.6+cl(fl)*1.4;c.shadowColor='rgba(150,200,255,.9)';c.shadowBlur=14;c.stroke();c.shadowBlur=0;c.font=`600 ${W<700?12:15}px Inter,system-ui,sans-serif`;c.textAlign='center';c.lineWidth=4;c.strokeStyle=`rgba(6,12,27,${a*.6})`;c.strokeText(nm,top[0],top[1]-11);c.fillStyle=`rgba(255,255,255,${a})`;c.fillText(nm,top[0],top[1]-11)}}
/* slow machines get a lighter picture by themselves */
let fr=0,ft=performance.now();function loop(t){draw(t/1000);if(++fr===50){const ms=(performance.now()-ft)/50;if(ms>30&&Q>.6){Q=Math.max(.6,Q*.78);size()}fr=0;ft=performance.now()}requestAnimationFrame(loop)}
init();size();addEventListener('resize',size);addEventListener('pointermove',e=>{pt=[(e.clientX/W-.5)*2,(e.clientY/H-.5)*2]},{passive:true});
if(RM){addEventListener('scroll',()=>requestAnimationFrame(()=>draw(0)),{passive:true})}else requestAnimationFrame(loop);
/* ---------- clock of the visitor */
const TZ=Intl.DateTimeFormat().resolvedOptions().timeZone||'',PC=PL[TZ]?PL[TZ].join(', '):TZ.includes('/')?TZ.split('/').pop().replace(/_/g,' '):'';
const ck=()=>{const d=new Date,p=new Intl.DateTimeFormat(undefined,{hour:'numeric',minute:'2-digit'}).formatToParts(d),v=k=>p.find(x=>x.type===k)?.value||'',o=-d.getTimezoneOffset(),a=Math.abs(o);$('#clk').innerHTML=`<b>${v('hour')}:${v('minute')}${v('dayPeriod')?`<small>${v('dayPeriod').toUpperCase()}</small>`:''}</b><span>${d.toLocaleDateString('en-GB',{weekday:'long',day:'numeric',month:'long'})}</span><span>${PC?PC+', ':''}GMT${o<0?'-':'+'}${Math.floor(a/60)}${a%60?':'+String(a%60).padStart(2,'0'):''}</span>`};ck();setInterval(ck,5000);
/* ---------- a real signature, checked in the visitor's own browser */
const hex=b=>[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,'0')).join(''),en=new TextEncoder,inp=$('#vt'),ORG=inp.value;let KP,SIG,ALG='Ed25519';
(async()=>{try{KP=await crypto.subtle.generateKey('Ed25519',false,['sign','verify']);SIG=await crypto.subtle.sign('Ed25519',KP.privateKey,en.encode(ORG))}catch(e){try{ALG='ECDSA P-256';KP=await crypto.subtle.generateKey({name:'ECDSA',namedCurve:'P-256'},false,['sign','verify']);SIG=await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},KP.privateKey,en.encode(ORG))}catch(e2){$('#vr').textContent='This browser cannot check signatures here.';return}}chk()})();
async function chk(){if(!SIG)return;const d=en.encode(inp.value),t=performance.now(),ok=await crypto.subtle.verify(ALG==='Ed25519'?'Ed25519':{name:'ECDSA',hash:'SHA-256'},KP.publicKey,SIG,d),ms=performance.now()-t,h=await crypto.subtle.digest('SHA-256',d);$('#vr').textContent=ok?`Genuine. Your browser checked it in ${ms<.1?'under 0.1':ms.toFixed(1)} ms.`:'Refused. One letter is not the one we signed.';$('#vb').style.setProperty('--v',ok?'#63E2A8':'#FF6B57');$('#vf').textContent=`${ALG} ${hex(SIG).slice(0,24)}…  SHA-256 ${hex(h).slice(0,24)}…`;alT=ok?0:1;$('#vx').textContent=ok?'Change one letter':'Put it back'}
inp.addEventListener('input',chk);$('#vx').onclick=()=>{inp.value=inp.value===ORG?ORG.replace('100','900'):ORG;chk()};
/* ---------- the parts of the original page that move */
let yr=false;const pbox=$('[data-ax-pricing]');const arts=()=>[...pbox.children];
$('#plans').addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;const t=b.textContent.trim();if(/^Monthly|^Yearly/.test(t)){yr=/^Y/.test(t);b.parentElement.outerHTML=yr?TOG:TOG0;pbox.innerHTML=(yr?PY:PM).map(x=>`<div class="h-full">${x}</div>`).join('');cut()}else if(/features/.test(t)){const a=b.closest('article');a.classList.toggle('op');lab(a)}});
const lab=a=>{const b=[...a.querySelectorAll('button')].find(b=>/features/.test(b.textContent)),n=a.querySelectorAll('li').length;if(b)b.firstChild.textContent=a.classList.contains('op')?'Show fewer features':`Show all ${n} features`};
const cut=()=>pbox.querySelectorAll('article').forEach(a=>{a.querySelectorAll('li').forEach((l,i)=>l.classList.toggle('x',i>4));lab(a)});const TOG0=[...document.querySelectorAll('#plans button')].find(b=>/^Monthly/.test(b.textContent.trim())).parentElement.outerHTML;cut();
document.addEventListener('click',e=>{const a=e.target.closest('#top a[href^="/"]');if(a){e.preventDefault();if(a.getAttribute('href')==='/plans')$('#plans').scrollIntoView({behavior:RM?'auto':'smooth'})}});
$('#dm').onclick=e=>{const b=e.target.closest('button');if(!b)return;force=b.dataset.l||null;document.querySelectorAll('#dm button').forEach(q=>q.setAttribute('aria-pressed',q===b));scrollTo({top:0,behavior:RM?'auto':'smooth'});if(RM)draw(0)};
