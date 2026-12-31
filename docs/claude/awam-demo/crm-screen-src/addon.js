/* AW-CRM-SCREEN add-on (31 Dec 2026, his 07:44 and 07:46 words): the CRM screen of the checklist
   docs/claude/AW-CRM-SCREEN-FEATURE-CHECKLIST-31DEC.md, placed INSIDE the CRM page of each approved package demo.
   The approved demo around it is not changed. Every line carries its own data-crs mark.
   window.CRS = {pkg, where(), isCrm()} is set by the host before this file runs. Sample people and deals: demo only. */
(()=>{
const CFG=window.CRS||{};
const PKN={business:'Business',business_pro:'Business Pro',business_premium:'Business Premium',business_max:'Business Max'};
/* the package table of the checklist: never a lock sign, only an offer */
const HAS={
 /* his 31 Dec 08:23 word; the same table as crm_parts293 in SQL E293: Business gets two parts, a higher package never has less */
 business:{d3:false,orbs:false,restore:false,rim:false,roles:false,room:false,stall:false,cmd:false,meet:false,proof:false,group:false,keep:0},
 business_pro:{d3:false,orbs:false,restore:true,rim:true,roles:false,room:true,stall:true,cmd:true,meet:true,proof:false,group:false,keep:14},
 business_premium:{d3:true,orbs:true,restore:true,rim:true,roles:true,room:true,stall:true,cmd:true,meet:true,proof:true,group:false,keep:30},
 business_max:{d3:true,orbs:true,restore:true,rim:true,roles:true,room:true,stall:true,cmd:true,meet:true,proof:true,group:true,keep:90}};
let pk=CFG.pkg||'business_max';
const root=document.createElement('section');
root.className='crs';root.id='crs';root.setAttribute('aria-label','CRM screen');root.dataset.crs='CRS-12';
root.innerHTML=`
 <div class="k-hd"><div><h2>Company book</h2><p>Leads, pipeline and shared work for the company.</p></div><div class="k-sp"></div>
  <div class="k-tg"><button data-v="rep" aria-pressed="false" data-crs="CRS-24">Rep</button><button data-v="man" aria-pressed="false" data-crs="CRS-24">Manager</button><button data-v="own" aria-pressed="true" data-crs="CRS-24">Owner</button>
  <button class="k-b3d" aria-pressed="true" data-crs="CRS-13">3D</button><button class="k-bfocus" aria-pressed="false" data-crs="CRS-9">Focus Mode</button></div></div>
 <div class="k-z1" data-crs="CRS-1" data-crs2="CRS-7"><canvas data-crs="CRS-8" data-crs2="CRS-23"></canvas><div class="k-tot"><span>Won this month</span><b class="k-num k-won">£0</b></div><div class="k-lanes"></div><div class="k-flat"></div><div class="k-tip"></div></div>
 <div class="k-offer k-o3d k-hide">The 3D pipeline view comes with <b>Business Premium</b> and <b>Business Max</b>. Everything below works the same on your package.</div>
 <div class="k-tiles" data-crs="CRS-10"></div>
 <div class="k-view" data-crs="CRS-24"></div>
 <div class="k-work">
  <div class="k-z2" data-crs="CRS-2" data-crs2="CRS-14"><header><h3 class="k-z2t">Pipeline</h3>
   <div class="k-tg"><button data-m="board" aria-pressed="true">Board</button><button data-m="grid" aria-pressed="false">Grid</button><button data-m="stall" aria-pressed="false" data-crs="CRS-18">Stalled</button><button data-m="queue" aria-pressed="false" data-crs="CRS-19">Today</button><button data-m="restore" aria-pressed="false" data-crs="CRS-25">Restore</button></div>
   <span class="k-upd k-z2u"></span></header><div class="k-z2b" data-crs="CRS-17" data-crs2="CRS-20"></div></div>
  <div class="k-z3">
   <div class="k-dock" data-crs="CRS-3"><h3>Next meeting <span>live</span></h3><div class="k-cd k-num">--:--</div><div class="k-cdw" style="font-size:12.5px;color:var(--c-mu)"></div><div class="k-mts" data-crs="CRS-15" style="margin-top:8px"></div><span class="k-soon">Join on ANEXOChat · Coming soon</span></div>
   <div class="k-dock" data-crs="CRS-4"><h3>Client health <span class="k-hu"></span></h3><div class="k-hl0" data-crs="CRS-21"></div></div>
   <div class="k-dock k-proof" data-crs="CRS-5"><h3>Proof of the last change <span class="k-pu"></span></h3><div class="k-pf"></div><button class="k-pcheck">Check again</button><button class="k-ptamper">Change one letter</button></div>
  </div></div>
 <div class="k-dockbar" data-crs="CRS-6" data-crs2="CRS-16"><span>New deal, invoice, mail or search…</span><kbd class="k-kbd">Ctrl K</kbd><button class="k-openp">Open</button></div>
 <div class="k-pal" hidden data-crs="CRS-22"><div class="k-box" role="dialog" aria-label="Commands"><input class="k-pq" placeholder="Type a command or a name" autocomplete="off"><ul class="k-pl"></ul><footer><span>↑ ↓ move</span><span>Enter choose</span><span>Esc close</span></footer></div></div>
 <div class="k-room" hidden data-crs="CRS-26" data-crs2="CRS-28"></div>
 <div class="k-toast" hidden></div>`;
/* the bar, the command list, the deal room and the messages stand over the whole page, free of any moving part of the host */
const ov=document.createElement('div');ov.className='crs k-ov';ov.id='crso';
for(const s of ['.k-dockbar','.k-pal','.k-room','.k-toast'])ov.append(root.querySelector(s));
const q=s=>root.querySelector(s)||ov.querySelector(s), qa=s=>[...root.querySelectorAll(s),...ov.querySelectorAll(s)];
const ST=[['new','New'],['qualified','Qualified'],['proposal','Proposal'],['negotiation','Negotiation'],['won','Won']];
const SL=k=>ST.find(s=>s[0]===k)[1];
const gb=v=>new Intl.NumberFormat('en-GB',{style:'currency',currency:'GBP',maximumFractionDigits:0}).format(v);
const NOW=Date.now(),H=3600e3,D=24*H;
let deals=[
 {id:1,co:'Halden Logistics',ti:'Fleet mail and CRM, 140 people',v:84000,s:'proposal',since:NOW-9*D,last:NOW-1*D,ow:'Sara'},
 {id:2,co:'Mirza & Sons',ti:'Company domain move',v:22000,s:'qualified',since:NOW-4*D,last:NOW-3*H,ow:'Bilal'},
 {id:3,co:'Northfield Clinics',ti:'Secure patient letters',v:126000,s:'negotiation',since:NOW-12*D,last:NOW-6*D,ow:'Sara'},
 {id:4,co:'Vela Studio',ti:'Design team workspace',v:9800,s:'new',since:NOW-1*D,last:NOW-2*H,ow:'Omar'},
 {id:5,co:'Kestrel Energy',ti:'Group mail, 9 sites',v:61000,s:'proposal',since:NOW-17*D,last:NOW-11*D,ow:'Bilal',auto:true},
 {id:6,co:'Oasis Retail',ti:'Shared inbox for support',v:14500,s:'new',since:NOW-2*D,last:NOW-1*D,ow:'Omar'},
 {id:7,co:'Bright Path School',ti:'Staff and parents mail',v:52000,s:'won',since:NOW-3*D,last:NOW-3*D,ow:'Sara'},
 {id:8,co:'Atlas Freight',ti:'Customs documents vault',v:73000,s:'qualified',since:NOW-6*D,last:NOW-5*D,ow:'Sara'}];
/* what each deal still needs: the next step and the promises found in its own mails (CRS-26, CRS-27) */
const RM={1:{n:['Send the final price',NOW+1*D],p:[['You','Final price by Friday','Mail of 22 Dec'],['Halden','Signed order in January','Mail of 24 Dec']],w:['Ingrid Halden, decides','Tom Reid, uses it']},
 2:{n:['Call about the move date',NOW+4*H],p:[['Mirza','List of 40 addresses','Mail of 29 Dec']],w:['Asad Mirza, decides']},
 3:{p:[['You','Sample of the sealed letter','Mail of 19 Dec']],w:['Dr Lena Vogt, decides','Purchasing, signs']},
 4:{n:['Show the shared calendar',NOW+2*D],p:[],w:['Mina Vela, decides']},
 5:{p:[['Kestrel','Site list','Mail of 14 Dec']],w:['Owen Kestrel, decides']},
 6:{n:['Answer two questions',NOW+1*D],p:[],w:['Rania Saleh, asks']},
 7:{n:['First training day',NOW+7*D],p:[['You','Move the old mail in the holidays','Mail of 21 Dec']],w:['Head teacher, decides']},
 8:{n:['Vault sample',NOW-1*D],p:[['You','Vault sample on Monday','Mail of 23 Dec']],w:['No main contact now']}};
const room=d=>RM[d.id]||(RM[d.id]={p:[],w:[]});
const late=d=>d.s!=='won'&&(!room(d).n||room(d).n[1]<Date.now());
let mine=false,view='own';const seen=()=>mine?deals.filter(d=>d.ow==='Sara'):deals;
let changed=[{id:1,co:'Halden Logistics',f:'Value',o:'£84,000',n:'£80,000',at:NOW-5*D,by:'Bilal',v:84000}];deals[0].v=80000;
let removed=[{id:9,co:'Fennel Foods',ti:'Trial ended',v:6000,s:'new',since:NOW-30*D,last:NOW-20*D,ow:'Omar',gone:NOW-2*D}];
const FROM={stall:'Business Pro',room:'Business Pro',restore:'Business Pro',cmd:'Business Pro',meet:'Business Pro',orbs:'Business Premium',roles:'Business Premium',proof:'Business Premium',d3:'Business Premium',group:'Business Max'};
const days=t=>Math.max(0,Math.floor((Date.now()-t)/D));
const work=t=>{let n=0;for(let x=t;x<Date.now();x+=D){const w=new Date(x).getDay();if(w&&w<6)n++}return n};
const stalled=d=>d.s!=='won'&&(days(d.last)>=5||work(d.since)>=10);
const readAt=Date.now();
const ago=()=>{const s=Math.round((Date.now()-readAt)/1000);return s<60?'updated just now':'updated '+Math.round(s/60)+' min ago'};
function toast(t,undo){const x=q('.k-toast');x.textContent=t;if(undo){const b=document.createElement('button');b.textContent='Undo';b.onclick=()=>{x.hidden=true;undo()};x.append(b)}x.hidden=false;clearTimeout(toast.k);toast.k=setTimeout(()=>x.hidden=true,undo?9000:3200)}

/* record chain, SHA-256 and SHA-512 (CRS-14, CRS-5) */
const enc=new TextEncoder(),hex=b=>[...new Uint8Array(b)].map(x=>x.toString(16).padStart(2,'0')).join('');
const chain=[];
/* a real Ed25519 signature made and checked in this browser; ML-DSA-65 is checked by the kernel of the real screen, the demo has no kernel */
let KP=null;const keys=()=>KP||(KP=crypto.subtle.generateKey({name:'Ed25519'},false,['sign','verify']).catch(()=>null));
async function signed(l,bad){const k=await keys();if(!k)return null;l.sig=l.sig||await crypto.subtle.sign('Ed25519',k.privateKey,enc.encode(l.s512));return crypto.subtle.verify('Ed25519',k.publicKey,l.sig,enc.encode(bad?l.s512.replace(/.$/,c=>c==='a'?'b':'a'):l.s512))}
async function addLine(text){const p=chain.length?chain[chain.length-1]:{s256:'0'.repeat(64),s512:'0'.repeat(128)};
 const body=`${chain.length+1}|${text}|${p.s256}`;
 chain.push({n:chain.length+1,text,body,s256:hex(await crypto.subtle.digest('SHA-256',enc.encode(body))),s512:hex(await crypto.subtle.digest('SHA-512',enc.encode(body+'|'+p.s512))),at:new Date()});proof()}
async function verify(tamper){let a='0'.repeat(64),b='0'.repeat(128);const t0=performance.now();
 for(const l of chain){const body=tamper&&l===chain[chain.length-1]?l.body.replace(/.$/,c=>c==='a'?'b':'a'):l.body;
  if(!body.endsWith(a))return{ok:false,n:l.n};
  const s1=hex(await crypto.subtle.digest('SHA-256',enc.encode(body))),s2=hex(await crypto.subtle.digest('SHA-512',enc.encode(body+'|'+b)));
  if(s1!==l.s256||s2!==l.s512)return{ok:false,n:l.n};a=s1;b=s2}return{ok:true,ms:performance.now()-t0}}
async function proof(t){const l=chain[chain.length-1];if(!l){q('.k-pf').textContent='Move a deal to see its record line.';return}
 const r=await verify(t),g=await signed(l,t);q('.k-pu').textContent='line '+l.n;
 q('.k-pf').innerHTML=`<div style="font-size:12.5px">${l.text}</div><code>SHA-256 ${l.s256.slice(0,32)}…</code><code>SHA-512 ${l.s512.slice(0,48)}…</code><ul class="k-sg"><li>${g===null?'Ed25519: this browser cannot check it':g?'✓ Ed25519 signature checked':'✕ Ed25519 signature refused'}</li><li>ML-DSA-65: checked by the kernel on the real screen</li></ul>`+(r.ok?`<div class="ok" style="font-size:12.5px">Chain verifies · checked by your browser in ${r.ms.toFixed(1)} ms · ${l.at.toLocaleTimeString()}</div>`:`<div class="bad" style="font-size:12.5px">Changed answer caught at line ${r.n} — the real screen shows Data unavailable</div>`)}
q('.k-pcheck').onclick=()=>proof(false);q('.k-ptamper').onclick=()=>proof(true);

function tiles(){const open=seen().filter(d=>d.s!=='won'),won=seen().filter(d=>d.s==='won');const w={new:.1,qualified:.25,proposal:.5,negotiation:.75};const pipe=open.reduce((a,d)=>a+d.v,0);
 const T=[['Open',gb(pipe),'grid',`${open.length} deals`],['Forecast',gb(open.reduce((a,d)=>a+d.v*(w[d.s]||0),0)),'grid','weighted by stage'],HAS[pk].stall?['At risk',String(seen().filter(stalled).length),'stall','no reply or too long in a stage']:['Next step late',String(seen().filter(late).length),'queue','call these first'],['Won this month',gb(won.reduce((a,d)=>a+d.v,0)),'board',`${won.length} won`],...(HAS[pk].roles?[['Coverage',Math.round(pipe/600000*100)+'%','grid','pipeline against the £600,000 target']]:[])];
 q('.k-tiles').innerHTML=T.map(t=>`<button class="k-tile" data-go="${t[2]}"><span>${t[0]}</span><b class="k-num">${t[1]}</b><em>${t[3]} · ${ago()}</em></button>`).join('');
 qa('.k-tile').forEach(b=>b.onclick=()=>mode(b.dataset.go));q('.k-won').textContent=gb(won.reduce((a,d)=>a+d.v,0))}

/* what each view adds (CRS-24) */
function views(){const v=q('.k-view');if(!HAS[pk].roles||view==='rep'){v.innerHTML='';return}
 const op=deals.filter(d=>d.s!=='won');
 if(view==='man'){v.innerHTML='<h3>The team</h3><div class="k-vw">'+['Sara','Bilal','Omar'].map(n=>{const a=op.filter(d=>d.ow===n);return `<div><b>${n}</b><span class="k-num">${gb(a.reduce((x,d)=>x+d.v,0))}</span><small>${a.length} open, ${a.filter(stalled).length} stalled, ${a.filter(late).length} without a next step in time</small></div>`}).join('')+'</div>';return}
 v.innerHTML=(HAS[pk].group?'<h3>Your companies</h3><div class="k-vw">'+[['Northwind Group','£1.9m open','74% of target'],['Northwind Energy','£860,000 open','91% of target'],['Northwind Homes','£410,000 open','38% of target, needs you']].map(c=>`<div><b>${c[0]}</b><span class="k-num">${c[1]}</span><small>${c[2]}</small></div>`).join('')+'</div>':'')+'<h3>Largest open deals</h3><div class="k-vw">'+[...op].sort((a,b)=>b.v-a.v).slice(0,3).map(d=>`<div role="button" tabindex="0" class="k-line" data-id="${d.id}"><b>${d.co}</b><span class="k-num">${gb(d.v)}</span><small>${SL(d.s)}, ${stalled(d)?'stalled':'moving'}, owner ${d.ow}</small></div>`).join('')+'</div>'}

let m='board';
/* the card moves at once; its line of the record is Pending until it was written and read back, then Verified. The demo waits as long as a slow connection (0.9 s) */
const badge=d=>d.pend?'<span class="k-vb k-pend">Pending…</span>':d.fresh?'<span class="k-vb k-new">✓ Verified</span>':'<span class="k-vb">✓ Verified</span>';
const SLOW=900,wait=t=>new Promise(r=>setTimeout(r,t));
async function moveTo(d,to){const was={s:d.s,since:d.since,last:d.last};d.s=to;d.since=d.last=Date.now();d.pend=true;delete d.fresh;all();if(HAS[pk].proof){q('.k-pu').textContent='writing…';q('.k-pf').innerHTML='<div class="k-wr">Pending: this move is being written into the record</div>'}
 if(to==='won'){gold(d);q('.k-won').animate([{textShadow:'0 0 0 #f5c76b'},{textShadow:'0 0 22px #f5c76b'},{textShadow:'0 0 0 #f5c76b'}],{duration:1400})}
 const mine_=d.job=(d.job||0)+1;await wait(SLOW);await addLine(`deal ${d.id} ${d.co} ${was.s} → ${to} by Sara`);const ok=(await verify(false)).ok;if(d.job!==mine_)return;
 delete d.pend;if(!ok){Object.assign(d,was);all();toast(`${d.co} went back: the record did not take the move.`);return}
 d.fresh=true;setTimeout(()=>{delete d.fresh},6000);tiles();views();render();
 toast(to==='won'?`${d.co} won · ${gb(d.v)} joins the month total.`:`${d.co} moved to ${SL(to)}. The move is in the company record.`)}
const card=d=>`<div class="k-card ${HAS[pk].stall&&stalled(d)?'k-stall':''}" draggable="true" tabindex="0" role="button" aria-label="Open ${d.co}" data-id="${d.id}"><b>${d.co}</b><small>${d.ti}</small><div class="k-row"><span class="k-num">${gb(d.v)}</span>${badge(d)}</div>${d.s==='won'||late(d)?'':`<div class="k-nx">${room(d).n[0]} · ${date(room(d).n[1])}</div>`}<div class="k-row"><span class="k-days">${HAS[pk].stall?work(d.since)+' work days here':SL(d.s)}</span>${d.auto?'<span class="k-auto">by a rule</span>':''}</div>${late(d)?`<span class="k-need" data-crs="CRS-27">${room(d).n?'Late: '+room(d).n[0]:'No next step'}</span>`:''}</div>`;
function mode(x){if(x==='restore'&&!HAS[pk].restore){toast('Bringing back a deleted deal or a changed value comes with Business Pro: 14 days, Business Premium 30, Business Max 90.');return}
 if(x==='stall'&&!HAS[pk].stall){toast('The list of stalled deals comes with Business Pro and above.');return}m=x;qa('[data-m]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.m===x));render()}
qa('[data-m]').forEach(b=>b.onclick=()=>mode(b.dataset.m));
function render(){q('.k-z2u').textContent=ago();const b=q('.k-z2b'),t=q('.k-z2t');
 if(m==='board'){t.textContent='Pipeline';b.innerHTML=`<div class="k-board">${ST.map(([k,l])=>{const a=seen().filter(d=>d.s===k);return `<div class="k-col" data-s="${k}"><h4><span>${l}</span><span class="k-num">${gb(a.reduce((x,d)=>x+d.v,0))}</span></h4>${a.map(card).join('')}</div>`}).join('')}</div>`;drag()}
 else if(m==='grid'||m==='stall'){const L=m==='stall'?seen().filter(stalled):seen();t.textContent=m==='stall'?'Stalled deals':'All deals';
  b.innerHTML=L.length?`<div class="k-gw"><table><thead><tr><th>Deal</th><th>Stage</th><th>Work days in stage</th><th>Last touch</th><th>Owner</th><th style="text-align:right">Value</th></tr></thead><tbody>${L.map(d=>`<tr class="k-line" tabindex="0" data-id="${d.id}"><td><b>${d.co}</b><br><small style="color:var(--c-mu)">${d.ti}</small></td><td>${SL(d.s)}</td><td class="k-num">${work(d.since)}</td><td>${days(d.last)} days ago${d.auto?' · by a rule':''}</td><td>${d.ow}</td><td class="k-num" style="text-align:right">${gb(d.v)}</td></tr>`).join('')}</tbody></table></div>`:'<p style="color:var(--c-mu)">Nothing is stalled.</p>'}
 else if(m==='queue'){t.textContent='Today';const Q=[['09:30','Call','Northfield Clinics','Agree the patient letter wording'],['11:00','Meeting','Halden Logistics','Proposal walk-through'],['14:00','Task','Kestrel Energy','Reply waiting 11 days'],['16:30','Promise','Atlas Freight','Send the vault sample, promised Monday']];
  b.innerHTML=`<div class="k-gw"><table><thead><tr><th>When</th><th>Kind</th><th>Who</th><th>What</th></tr></thead><tbody>${Q.map(x=>`<tr><td class="k-num">${x[0]}</td><td>${x[1]}</td><td>${x[2]}</td><td>${x[3]}</td></tr>`).join('')}</tbody></table></div>`}
 else{const K=HAS[pk].keep,left=g=>Math.max(0,K-days(g)),bar=g=>`<div class="k-left"><i style="width:${left(g)/K*100}%"></i></div><small>${left(g)} of ${K} days left</small>`;
  t.textContent=`Restore, ${K} days`;b.innerHTML=`<p class="k-say">Deleted a deal or changed a value by mistake? Press the button and it is as it was, with its mails and its history.</p>`+(removed.length+changed.length?'':'<p style="color:var(--c-mu)">Nothing was deleted or changed.</p>')
  +removed.map(d=>`<div class="k-back"><span class="k-tag">Deleted</span><div><b>${d.co}</b><small>${gb(d.v)}, ${SL(d.s)}, deleted ${days(d.gone)?days(d.gone)+' days ago':'today'} by ${d.ow}</small>${bar(d.gone)}</div><button data-r="${d.id}" class="k-put">Restore</button></div>`).join('')
  +changed.map((c,i)=>`<div class="k-back"><span class="k-tag">Changed</span><div><b>${c.co}</b><small>${c.f}: <s>${c.n}</s> → <strong>${c.o}</strong>, changed ${days(c.at)?days(c.at)+' days ago':'today'} by ${c.by}</small>${bar(c.at)}</div><button data-u="${i}" class="k-put">Put back ${c.v?c.o:''}</button></div>`).join('');
  qa('[data-u]').forEach(x=>x.onclick=()=>putBack(changed[+x.dataset.u]));qa('[data-r]').forEach(x=>x.onclick=()=>bring(removed.find(r=>r.id==x.dataset.r)))}
 const n=removed.length+changed.length,rb=q('[data-m="restore"]');rb.textContent=n&&HAS[pk].restore?`Restore · ${n}`:'Restore'}
async function putBack(c){changed=changed.filter(y=>y!==c);const d=deals.find(y=>y.id===c.id);if(d){if(c.v)d.v=c.v;else room(d).n=c.back}await addLine(`put back ${c.f} of deal ${c.id} ${c.co}`);toast(`${c.f} of ${c.co} is back to ${c.o}.`);all()}
async function bring(d){removed=removed.filter(r=>r!==d);delete d.gone;if(!deals.includes(d))deals.push(d);await addLine(`restore deal ${d.id} ${d.co}`);toast(d.co+' is back, and the restore is in the record.');all()}
/* the room of one deal: works by mouse, finger and keyboard (CRS-26, CRS-27, CRS-28) */
let ro=null,back=null;
const date=t=>new Date(t).toLocaleDateString([],{weekday:'short',day:'numeric',month:'short'});
function stepBox(d){const x=room(d),el=q('.k-room');if(el.hidden)back=document.activeElement;ro=d;const bad=late(d);
 el.innerHTML=`<div class="k-rbox k-small" role="dialog" aria-modal="true" aria-label="Next step"><header><div><h3>${d.co}</h3><p>${d.ti}</p></div><b class="k-num">${gb(d.v)}</b><button class="k-rx" aria-label="Close">✕</button></header>
 <section><h4>Next step</h4><p class="${bad?'bad':''}">${x.n?x.n[0]+', '+date(x.n[1])+(bad?', late':''):'Nothing is planned. A deal without a next step gets forgotten.'}</p><form class="k-nf"><input required maxlength="80" placeholder="What happens next" aria-label="What happens next"><input type="date" required aria-label="On which day"><button>Save</button></form></section>
 <div class="k-offer">The whole room of a deal, with its people, promises and history, comes with <b>Business Pro</b>.</div></div>`;
 el.hidden=false;const R=s=>el.querySelector(s);R('.k-rx').focus();R('.k-rx').onclick=shut;el.onclick=e=>{if(e.target===el)shut()};
 R('.k-nf').onsubmit=async e=>{e.preventDefault();const [a,b]=e.target.elements;x.n=[a.value.trim(),new Date(b.value+'T12:00').getTime()];await addLine(`next step deal ${d.id} ${d.co} by Sara`);all();shut();toast('Next step saved.')}}
function openRoom(id){const d=deals.find(x=>x.id==id);if(!d)return;if(!HAS[pk].room)return stepBox(d);ro=d;const x=room(d),i=ST.findIndex(s=>s[0]===d.s),el=q('.k-room');if(el.hidden)back=document.activeElement;
 el.innerHTML=`<div class="k-rbox" role="dialog" aria-modal="true" aria-label="${d.co}"><header><div><h3>${d.co}</h3><p>${d.ti}</p></div><b class="k-num">${gb(d.v)}</b><button class="k-rx" aria-label="Close">✕</button></header>
 <ol class="k-steps">${ST.map((s,n)=>`<li class="${n<i?'k-did':n===i?'k-now':''}">${s[1]}${n===i?`<small>${work(d.since)} work days</small>`:''}</li>`).join('')}</ol>
 <div class="k-two"><aside><h4>Facts</h4><dl><dt>Stage</dt><dd>${SL(d.s)}</dd><dt>Value</dt><dd class="k-num">${gb(d.v)}</dd><dt>Owner</dt><dd>${d.ow}</dd><dt>Last mail</dt><dd>${days(d.last)?days(d.last)+(days(d.last)===1?' day ago':' days ago'):'today'}</dd><dt>Entered this stage</dt><dd>${date(d.since)}</dd></dl><h4>People</h4><ul>${x.w.map(p=>`<li>${p}</li>`).join('')||'<li>Nobody yet</li>'}</ul></aside><div>
 <section><h4>Next step</h4>${x.n?`<p class="${x.n[1]<Date.now()&&d.s!=='won'?'bad':''}">${x.n[0]}, ${date(x.n[1])}${x.n[1]<Date.now()&&d.s!=='won'?', late':''}</p>`:'<p class="bad">Nothing is planned. A deal without a next step gets forgotten.</p>'}
  <form class="k-nf"><input required maxlength="80" placeholder="What happens next" aria-label="What happens next"><input type="date" required aria-label="On which day"><button>Save</button></form></section>
 <section><h4>Promises in the mails</h4>${x.p.length?'<ul>'+x.p.map(p=>`<li><b>${p[0]}</b> ${p[1]}<small>${p[2]}</small></li>`).join('')+'</ul>':'<p>No promise in the mails of this deal.</p>'}</section>
 <section><h4>Timeline</h4><ul class="k-tl"><li>${days(d.last)?date(d.last):'Today'}<small>Mail from ${d.co}</small></li><li>${date(d.since)}<small>Moved to ${SL(d.s)}${d.auto?' by a rule':' by '+d.ow}</small></li></ul><details data-crs="CRS-20"><summary>3 steps made by rules</summary><ul><li>Owner set to ${d.ow}<small>rule: new lead</small></li><li>Reminder made<small>rule: no answer for 5 days</small></li><li>Label added<small>rule: value over £50,000</small></li></ul></details></section></div></div>
 <form class="k-lf" hidden><input required maxlength="80" placeholder="Why was it lost" aria-label="Why was it lost"><button>Mark as lost</button></form>
 <footer>${i<4?`<button class="k-mv">Move to ${ST[i+1][1]}</button><button class="k-lost">Lost</button><button class="k-del">Delete</button>`:''}</footer></div>`;
 el.hidden=false;const R=s=>el.querySelector(s);R('.k-rx').focus();R('.k-rx').onclick=shut;el.onclick=e=>{if(e.target===el)shut()};
 R('.k-nf').onsubmit=async e=>{e.preventDefault();const [a,b]=e.target.elements;const was=x.n;x.n=[a.value.trim(),new Date(b.value+'T12:00').getTime()];changed.unshift({id:d.id,co:d.co,f:'Next step',o:was?was[0]:'empty',n:x.n[0],at:Date.now(),by:'Sara',back:was});await addLine(`next step deal ${d.id} ${d.co} by Sara`);all();openRoom(d.id);toast('Next step saved, and it stands in the record.')};
 if(i<4){R('.k-mv').onclick=()=>{moveTo(d,ST[i+1][0]);openRoom(d.id)};
  R('.k-del').onclick=async()=>{deals=deals.filter(y=>y!==d);d.gone=Date.now();removed.unshift(d);await addLine(`delete deal ${d.id} ${d.co} by Sara`);shut();all();toast(`${d.co} was deleted. It stays in Restore for ${HAS[pk].keep} days.`,()=>bring(d))};
  R('.k-lost').onclick=()=>{R('.k-lf').hidden=false;R('.k-lf input').focus()};
  R('.k-lf').onsubmit=async e=>{e.preventDefault();deals=deals.filter(y=>y!==d);d.gone=Date.now();removed.push(d);await addLine(`lost deal ${d.id} ${d.co}, reason written, by Sara`);shut();all();toast(`${d.co} is lost. The reason stays with the deal.`)}}}
function shut(){q('.k-room').hidden=true;const id=ro&&ro.id;ro=null;const c=id&&q(`[data-id="${id}"]`);if(c)c.focus();else if(back)back.focus()}
root.addEventListener('click',e=>{const c=e.target.closest('.k-card[data-id],.k-line');if(c)openRoom(c.dataset.id)});
for(const box of [root,ov])box.addEventListener('keydown',e=>{const el=q('.k-room');if(!el.hidden){if(e.key==='Escape'){e.stopPropagation();shut()}else if(e.key==='Tab'){const f=[...el.querySelectorAll('button,input')].filter(x=>x.getClientRects().length),a=document.activeElement;if(e.shiftKey&&a===f[0]){e.preventDefault();f[f.length-1].focus()}else if(!e.shiftKey&&a===f[f.length-1]){e.preventDefault();f[0].focus()}}return}
 if((e.key==='Enter'||e.key===' ')&&e.target.matches('.k-card[data-id],.k-line')){e.preventDefault();openRoom(e.target.dataset.id)}});
/* a won deal flies as a gold light into the total of the month (CRS-13) */
function gold(d){const z=q('.k-z1'),t=q('.k-tot');if(!on3d()||matchMedia('(prefers-reduced-motion: reduce)').matches)return;const g=document.createElement('i');g.className='k-gold';z.append(g);const Z=z.getBoundingClientRect(),T=t.getBoundingClientRect();
 g.animate([{left:'88%',top:'62%',transform:'scale(.6)',opacity:0},{left:'88%',top:'50%',transform:'scale(1.5)',opacity:1,offset:.35},{left:(T.right-Z.left-30)+'px',top:(T.top-Z.top+22)+'px',transform:'scale(.3)',opacity:0}],{duration:1500,easing:'cubic-bezier(.4,0,.2,1)'}).onfinish=()=>g.remove()}
function drag(){qa('.k-card[draggable]').forEach(c=>{c.ondragstart=e=>{e.dataTransfer.setData('text/plain',c.dataset.id);c.classList.add('k-snap')};c.ondragend=()=>c.classList.remove('k-snap')});
 qa('.k-col').forEach(col=>{col.ondragover=e=>{e.preventDefault();col.classList.add('k-over')};col.ondragleave=()=>col.classList.remove('k-over');
  col.ondrop=async e=>{e.preventDefault();col.classList.remove('k-over');const d=deals.find(x=>x.id==e.dataTransfer.getData('text/plain'));if(!d||d.s===col.dataset.s)return;moveTo(d,col.dataset.s)}})}


const MEET=[{t:NOW+47*60e3,who:'Halden Logistics',what:'Proposal walk-through',tz:'Asia/Singapore',city:'Singapore'},{t:NOW+3*H,who:'Northfield Clinics',what:'Letter wording',tz:'Asia/Dubai',city:'Dubai'},{t:NOW+6*H,who:'Mirza & Sons',what:'Domain move plan',tz:'Europe/London',city:'London'}];
const skyOf=h=>h<6||h>=20?'linear-gradient(#0b1430,#1c2a55)':h<9?'linear-gradient(#f5a26b,#7c8fd6)':h<17?'linear-gradient(#5fa8ff,#cfe6ff)':'linear-gradient(#ff8a5b,#3a3f8f)';
function dock(){const H=HAS[pk],box=(s,on)=>q(s).closest('.k-dock').classList.toggle('k-hide',!on);box('.k-cd',H.meet);box('.k-hl0',H.orbs);box('.k-pf',H.proof);q('.k-dockbar').classList.toggle('k-hide',!H.cmd);
 const w=[];if(!H.meet)w.push(['Next meeting, the time in your client’s city, the deal room, stalled deals and Restore','Business Pro']);if(!H.orbs)w.push(['Client health, proof of every change, manager and owner views and the 3D pipeline','Business Premium']);
 let o=q('.k-more');if(!o){o=document.createElement('div');o.className='k-dock k-more';q('.k-z3').append(o)}o.classList.toggle('k-hide',!w.length);o.innerHTML='<h3>When you grow</h3>'+w.map(x=>`<p>${x[0]}: <b>${x[1]}</b></p>`).join('')}
/* honest list: what is not built yet has its own box and never stands beside the working parts (his 08:33 word) */
function soon(){let o=q('.k-soonbox');if(!o){o=document.createElement('div');o.className='k-dock k-soonbox';q('.k-z3').append(o)}o.innerHTML='<h3>Coming soon</h3><p>Join a meeting on ANEXOChat</p><p>Connections to the apps of other companies</p><small>Not built yet, so no package counts them.</small>'}
/* what the hour in the client's city means for a call */
const say=h=>h<6||h>=22?['Night, do not call','no']:h<8?['Early morning, wait','no']:h<18?['Working hours, good time to call','yes']:['Evening, better write a mail','mid'];
function cal(){if(!HAS[pk].meet)return;const n=MEET[0],l=Math.max(0,n.t-Date.now());q('.k-cd').textContent=`${String(Math.floor(l/60e3)).padStart(2,'0')}:${String(Math.floor(l%60e3/1000)).padStart(2,'0')}`;q('.k-cdw').textContent=`${n.what} · ${n.who}`;
 q('.k-mts').innerHTML=MEET.map(x=>{const lh=+new Intl.DateTimeFormat('en-GB',{hour:'numeric',hourCycle:'h23',timeZone:x.tz}).format(new Date()),lt=new Intl.DateTimeFormat('en-GB',{hour:'2-digit',minute:'2-digit',timeZone:x.tz}).format(new Date());
  const y=say(lh);return `<div class="k-mt"><span class="k-sky" style="background:${skyOf(lh)}" title="Light in ${x.city} now"><i>${lh<6||lh>=20?'☾':'☀'}</i></span><div><b>${x.city} <span class="k-num">${lt}</span></b><small class="k-say-${y[1]}">${y[0]}</small><small>${x.who}, ${new Date(x.t).toLocaleTimeString([],{hour:'2-digit',minute:'2-digit'})} your time</small></div></div>`}).join('')}
function health(){dock();soon();const h=q('.k-hl0');if(!HAS[pk].orbs){h.innerHTML='<div class="k-offer">Client health from real facts comes with <b>Business Premium</b>.</div>';q('.k-hu').textContent='';return}
 const C=[['Bright Path School','ok','Healthy','replied today','up','Say thank you'],['Halden Logistics','ok','Stable','2 promises on time','level','Keep the date'],['Northfield Clinics','amb','At risk','an answer waits 52 hours','down','Answer now'],['Kestrel Energy','amb','At risk','an answer waits 11 days','down','Call today'],['Atlas Freight','risk','Critical','the main contact left','down','Find a new contact']];
 const TR={up:'↗ better',level:'→ same',down:'↘ worse'};
 q('.k-hu').textContent=ago();h.innerHTML=C.map(c=>`<div class="k-hl"><span class="k-orb ${c[1]}"></span><div><b>${c[0]}</b><small>${c[2]}, ${c[3]} · ${TR[c[4]]}</small></div><button data-act="${c[0]}">${c[5]}</button></div>`).join('');
 qa('[data-act]').forEach(b=>b.onclick=()=>{const d=deals.find(x=>x.co===b.dataset.act);d?openRoom(d.id):toast('This client has no open deal.')})}

/* zone 1: ONE shared renderer for every 3D part (CRS-8, CRS-23) */
const AC3=0x5fa8ff;
let R,S,CAM,nodes=[],raf=0,inview=true;
/* Focus Mode or 2D: the loop stops, the shapes and the renderer are given back and the canvas leaves the page. Nothing is drawn, so the fan rests */
const wipe=()=>{nodes.forEach(n=>{S.remove(n);n.traverse(o=>{o.geometry&&o.geometry.dispose();o.material&&o.material.dispose()})});nodes=[]};
function stop3d(){cancelAnimationFrame(raf);raf=0;const c=q('canvas');if(R){wipe();R.dispose();R.forceContextLoss&&R.forceContextLoss();R=S=CAM=null}if(c)c.remove();q('.k-tip').style.display='none'}
function canvas(){let c=q('canvas');if(!c){c=document.createElement('canvas');c.dataset.crs='CRS-8';c.dataset.crs2='CRS-23';q('.k-z1').prepend(c);hover(c)}return c}
window.CRS_3D=()=>({running:!!raf,renderer:!!R,canvas:!!q('canvas')});
const on3d=()=>HAS[pk].d3&&q('.k-b3d').getAttribute('aria-pressed')==='true'&&q('.k-bfocus').getAttribute('aria-pressed')!=='true';
function build3d(){const z=q('.k-z1');
 q('.k-lanes').innerHTML=ST.map(([k,l])=>{const a=deals.filter(d=>d.s===k);return `<div><b>${l}</b>${gb(a.reduce((x,d)=>x+d.v,0))}</div>`}).join('');
 q('.k-flat').innerHTML=ST.map(([k,l])=>{const a=deals.filter(d=>d.s===k);return `<span>${l} · ${a.length} · ${gb(a.reduce((x,d)=>x+d.v,0))}</span>`}).join('');
 z.classList.toggle('k-hide',!HAS[pk].d3);q('.k-o3d').classList.toggle('k-hide',HAS[pk].d3);z.classList.toggle('k-slim',!on3d());
 q('.k-b3d').classList.toggle('k-hide',!HAS[pk].d3);q('.k-bfocus').classList.toggle('k-hide',!HAS[pk].d3);
 q('.k-b3d').textContent=on3d()?'3D':'2D';if(!on3d()||!window.THREE||!root.isConnected){stop3d();return}
 const cv=canvas(),w=cv.clientWidth||600,h=cv.clientHeight||150;
 if(!R){R=new THREE.WebGLRenderer({canvas:cv,antialias:true,alpha:true});S=new THREE.Scene();CAM=new THREE.PerspectiveCamera(32,w/h,.1,100);S.add(new THREE.AmbientLight(0x8fb4ff,.55));const dl=new THREE.DirectionalLight(0xffffff,.6);dl.position.set(2,5,4);S.add(dl)}
 R.setPixelRatio(Math.min(2,devicePixelRatio));R.setSize(w,h,false);CAM.fov=18;CAM.aspect=w/h;{const ds=10.5/(w/h)/2/Math.tan(9*Math.PI/180);CAM.position.set(0,ds*.3+.2,ds)};CAM.lookAt(0,-.12,0);CAM.updateProjectionMatrix();
 wipe();const span=10;
 ST.forEach(([k],i)=>{const g=new THREE.Mesh(new THREE.BoxGeometry(span/5-.25,.04,2.2),new THREE.MeshPhysicalMaterial({color:i===4?0xf5c76b:AC3,transparent:true,opacity:.18,roughness:.1,metalness:.2}));g.position.set(-span/2+span/10+i*span/5,-.42,0);g.add(new THREE.LineSegments(new THREE.EdgesGeometry(g.geometry),new THREE.LineBasicMaterial({color:i===4?0xf5c76b:AC3,transparent:true,opacity:.75})));S.add(g);nodes.push(g)});
 deals.filter(d=>d.v>=50000).forEach((d,j)=>{const i=ST.findIndex(s=>s[0]===d.s);const mm=new THREE.Mesh(new THREE.OctahedronGeometry(.18+Math.min(.22,d.v/600000),0),new THREE.MeshPhysicalMaterial({color:d.s==='won'?0xf5c76b:AC3,emissive:d.s==='won'?0x6b4a10:AC3,emissiveIntensity:.28,roughness:.55,metalness:.25,flatShading:true}));mm.position.set(-span/2+span/10+i*span/5+((j%3)-1)*.45,0,(j%2)*.5-.25);mm.userData=d;mm.add(new THREE.LineSegments(new THREE.EdgesGeometry(mm.geometry),new THREE.LineBasicMaterial({color:0xffffff,transparent:true,opacity:.55})));S.add(mm);nodes.push(mm)});
 /* calm movement needs 30 pictures a second, not 120; nothing is drawn while the stage is out of view or the tab is hidden */
 cancelAnimationFrame(raf);let lt=0;const loop=t=>{if(!root.isConnected||!R){raf=0;return}raf=requestAnimationFrame(loop);if(!inview||t-lt<30)return;lt=t;nodes.forEach((n,i)=>{if(n.userData.id){n.rotation.y=t/1600+i;n.position.y=Math.sin(t/900+i)*.08}});R.render(S,CAM)};
 if(matchMedia('(prefers-reduced-motion: reduce)').matches)R.render(S,CAM);else raf=requestAnimationFrame(loop)}
function hover(cv){cv.addEventListener('mousemove',e=>{if(!R)return;const r=e.target.getBoundingClientRect(),v=new THREE.Vector2((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1),rc=new THREE.Raycaster();rc.setFromCamera(v,CAM);
 const hit=rc.intersectObjects(nodes.filter(n=>n.userData.id))[0],tip=q('.k-tip');if(!hit){tip.style.display='none';return}
 const d=hit.object.userData,line=[...chain].reverse().find(l=>l.text.includes(`deal ${d.id} `));
 tip.innerHTML=`<b>${d.co}</b> · ${gb(d.v)}<br>${SL(d.s)} · ${work(d.since)} work days<br>${line?`<code>line ${line.n} · ${line.s256.slice(0,24)}…</code>`:'<span style="color:#7d90b3">No move yet in this session</span>'}`;
 tip.style.display='block';tip.style.left=Math.min(r.width-270,e.clientX-r.left+12)+'px';tip.style.top=(e.clientY-r.top+12)+'px'});
cv.addEventListener('mouseleave',()=>q('.k-tip').style.display='none')}
hover(q('canvas'));new IntersectionObserver(e=>inview=e[0].isIntersecting).observe(q('.k-z1'));
q('.k-b3d').onclick=()=>{const p=q('.k-b3d').getAttribute('aria-pressed')==='true';q('.k-b3d').setAttribute('aria-pressed',!p);build3d()};
q('.k-bfocus').onclick=()=>{const p=q('.k-bfocus').getAttribute('aria-pressed')==='true';q('.k-bfocus').setAttribute('aria-pressed',!p);root.classList.toggle('focus',!p);build3d();if(!p)toast('Focus Mode: the 3D is switched off, nothing is drawn. Your work stays.')};
qa('[data-v]').forEach(b=>b.onclick=()=>{const k=b.dataset.v;if(k!=='rep'&&!HAS[pk].roles){toast('Manager and owner views come with Business Premium and Business Max.');return}
 qa('[data-v]').forEach(x=>x.setAttribute('aria-pressed',x===b));mine=k==='rep';view=k;all();toast(k==='rep'?'Rep view: your own deals and today.':k==='man'?'Manager view: the team, stalled deals and coverage.':'Owner view: revenue, coverage and risk across the company.')});

/* zone 4: commands (CRS-6, CRS-22) */
const CMDS=[['Recent','Halden Logistics',''],['Recent','Northfield Clinics',''],['Create','New deal','N'],['Create','New invoice','I'],['Create','New mail','C'],['Go to','Stalled deals','S'],['Go to','Today','T'],['Go to','Restore','R'],['Go to','Pipeline','P']];
let sel=0,last=null;
const fz=(a,t)=>{a=a.toLowerCase();t=t.toLowerCase();let i=0;for(const c of t)if(c===a[i])i++;if(i===a.length)return true;return t.split(' ').some(w=>near(a,w.slice(0,a.length+1))||near(a,w))||near(a,t)};
/* one wrong or missing letter in four is forgiven */
function near(a,b){if(a.length<3)return false;let p=[...Array(b.length+1).keys()];for(let i=1;i<=a.length;i++){const c=[i];for(let k=1;k<=b.length;k++)c[k]=Math.min(p[k]+1,c[k-1]+1,p[k-1]+(a[i-1]!==b[k-1]));p=c}return p[b.length]<=Math.max(1,Math.floor(a.length/4))}
function pal(){const v=q('.k-pq').value.trim(),L=CMDS.filter(c=>!v||fz(v,c[1]));sel=Math.min(sel,Math.max(0,L.length-1));let g='',h='';L.forEach((c,i)=>{if(c[0]!==g){g=c[0];h+=`<li class="g">${g}</li>`}h+=`<li class="c ${i===sel?'sel':''}" data-i="${i}"><span>${c[1]}</span><kbd>${c[2]}</kbd></li>`});q('.k-pl').innerHTML=h||'<li class="g">No match</li>';qa('.k-pl .c').forEach(li=>li.onclick=()=>run(L[+li.dataset.i]));return L}
const openPal=()=>{last=document.activeElement;q('.k-pal').hidden=false;q('.k-pq').value='';sel=0;pal();q('.k-pq').focus()};
const closePal=()=>{q('.k-pal').hidden=true;last&&last.focus&&last.focus()};
function run(c){if(!c)return;closePal();({'Stalled deals':'stall','Today':'queue','Pipeline':'board','Restore':'restore'})[c[1]]?mode(({'Stalled deals':'stall','Today':'queue','Pipeline':'board','Restore':'restore'})[c[1]]):(()=>{const d=deals.find(x=>x.co===c[1]);d?openRoom(d.id):toast(c[1]+' opens here in the real CRM.')})()}
q('.k-openp').onclick=openPal;q('.k-pq').oninput=()=>{sel=0;pal()};
q('.k-pq').onkeydown=e=>{const L=pal();if(e.key==='ArrowDown'){sel=Math.min(L.length-1,sel+1);pal();e.preventDefault()}else if(e.key==='ArrowUp'){sel=Math.max(0,sel-1);pal();e.preventDefault()}else if(e.key==='Enter')run(L[sel]);else if(e.key==='Escape')closePal()};
q('.k-pal').onclick=e=>{if(e.target===q('.k-pal'))closePal()};
q('.k-kbd').textContent=/Mac|iPhone|iPad/.test(navigator.platform)?'⌘ K':'Ctrl K';
addEventListener('keydown',e=>{if(!root.isConnected)return;if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='k'&&HAS[pk].cmd){e.preventDefault();q('.k-pal').hidden?openPal():closePal()}});
/* dock rim light follows the hour, each package in its own colours (CRS-16) */
function rim(){const h=CFG.hour?CFG.hour():new Date().getHours(),c=h<6||h>=20?'#7c8fd6':h<11?'#f5a26b':h<17?'#5fa8ff':'#ff8a5b';for(const box of [root,ov])box.style.setProperty('--c-rim',HAS[pk].rim?c:'#5fa8ff')}
function theme(){const host=root.parentElement||document.body;let el=host,bg='';while(el&&el!==document.documentElement){bg=getComputedStyle(el).backgroundColor;if(bg&&!/rgba?\(0, 0, 0, 0\)|transparent/.test(bg))break;el=el.parentElement}
 if(!bg||/rgba?\(0, 0, 0, 0\)|transparent/.test(bg))bg=getComputedStyle(document.body).backgroundColor;const n=(bg.match(/\d+(\.\d+)?/g)||[0,0,0]).map(Number);const lt=CFG.dark?!CFG.dark():(pk==='business_pro'&&(.2126*n[0]+.7152*n[1]+.0722*n[2])/255>.55);root.classList.toggle('light',lt);ov.classList.toggle('light',lt)}
function all(){tiles();views();render();health();build3d()}
function setPk(p){pk=HAS[p]?p:'business_max';view=HAS[pk].roles?'own':'rep';mine=!HAS[pk].roles&&false;if(!HAS[pk].roles)qa('[data-v]').forEach(x=>x.setAttribute('aria-pressed',x.dataset.v==='rep'));if(!HAS[pk].restore&&m==='restore')m='board';rim();all()}
window.CRS_SET=setPk;
/* keep the one CRM screen at the top of the host's CRM page; the same node moves back after every redraw of the host */
let shown=false;
function place(){const want=CFG.isCrm&&CFG.isCrm();const where=want&&CFG.where&&CFG.where();
 if(want&&where){if(root.parentElement!==where.parent||root.nextSibling!==where.before){where.parent.insertBefore(root,where.before||null)}
  if(CFG.plan){const p=CFG.plan();if(p&&p!==pk)setPk(p)}
  if(!ov.isConnected)document.body.append(ov);theme();if(!shown){shown=true;all()}else if(on3d()&&!raf)build3d()}
 else if(root.isConnected){root.remove();ov.remove();q('.k-room').hidden=true;stop3d();shown=false}}
addLine('deal 7 Bright Path School negotiation → won by Sara').then(()=>{setPk(pk);place();const watch=t=>new MutationObserver(()=>place()).observe(t,{childList:true,subtree:true});watch(document.body);new MutationObserver(()=>{place();if(root.isConnected)rim()}).observe(document.body,{attributes:true,attributeFilter:['class','data-t']});const sh=CFG.shadow&&CFG.shadow();if(sh){const st=document.createElement('style');st.textContent=document.getElementById('crs-css').textContent;sh.appendChild(st);watch(sh)}place();setInterval(()=>{if(root.isConnected){cal();}},1000);setInterval(()=>{if(root.isConnected){tiles();q('.k-z2u').textContent=ago();if(HAS[pk].orbs)q('.k-hu').textContent=ago()}},30000);cal()});
addEventListener('resize',()=>{if(root.isConnected&&on3d())build3d()});
})();
