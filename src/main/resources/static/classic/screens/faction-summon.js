// Classic — Triệu Hồi Hệ (UIHighCall): triệu hồi, chuyển đổi và tiệm hệ.
import { GameApi } from '../core/api.js';
import { originalName } from '../core/hero-map.js';
import { escapeHtml, fmtCompact, refreshState, showToast, state } from '../core/state.js';

let layer=null, data=null, factionCode='SCIENCE', tab='summon', selectedHero='', busy=false, lastPulls=[];
const FACTIONS=[
 {code:'SCIENCE',name:'Khoa Học',color:'#38bdf8',icon:'🔬'},
 {code:'MAGIC',name:'Ma Pháp',color:'#22c55e',icon:'✨'},
 {code:'COMBAT',name:'Chiến Đấu',color:'#ef4444',icon:'⚔️'},
 {code:'DEMON',name:'Ác Ma',color:'#a855f7',icon:'😈'},
 {code:'DIVINE',name:'Thần Minh',color:'#facc15',icon:'🌟'}
];
const CSS=[
'.cf-panel{position:absolute;inset:0;z-index:25;overflow:auto;background:radial-gradient(ellipse at 50% 0,#303a50 0,#17182a 50%,#090b16 100%);color:#f7ecd5;font-family:system-ui,sans-serif;padding:19px 14px 32px;box-sizing:border-box}',
'.cf-panel *{box-sizing:border-box}.cf-top{display:flex;align-items:center;justify-content:space-between;border-bottom:1px solid #98794e;padding:3px 2px 14px}.cf-kicker{font-size:10px;letter-spacing:3px;color:#e3c27b;font-weight:900}.cf-title{font-size:27px;font-weight:950}.cf-close{width:40px;height:40px;border:1px solid #aa8c5d;border-radius:11px;background:#30243a;color:#fff;font-size:24px}',
'.cf-res{display:grid;grid-template-columns:repeat(3,1fr);gap:6px;margin:13px 0}.cf-res span{background:#101627;border:1px solid #796346;border-radius:9px;padding:9px 4px;text-align:center;font-size:10px;color:#d7c6a3}.cf-res b{display:block;color:#fff0c8;font-size:15px;margin-top:3px}',
'.cf-tabs{display:flex;gap:6px;margin:14px 0}.cf-tab{flex:1;padding:10px 3px;border:1px solid #816b4b;border-radius:9px;background:#191b2d;color:#d8c9a9;font-size:11px;font-weight:900}.cf-tab.active{background:linear-gradient(#e6c675,#99622f);color:#26190d}',
'.cf-factions{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:5px;margin:12px 0}.cf-faction{border:1px solid var(--fc);border-radius:9px;background:#111827;padding:9px 2px;text-align:center;color:#f8eacb;font-size:10px}.cf-faction.active{background:color-mix(in srgb,var(--fc),#151526 60%);box-shadow:0 0 12px var(--fc)}.cf-faction i{display:block;font-style:normal;font-size:19px;margin-bottom:4px}',
'.cf-card{border:1px solid #816a4b;border-radius:14px;padding:14px;margin:11px 0;background:linear-gradient(145deg,#25243a,#111827);box-shadow:0 8px 18px #0006}.cf-heading{font-size:16px;font-weight:950;color:#ffe5a7}.cf-desc{font-size:11px;color:#c6b48e;line-height:1.5;margin-top:5px}.cf-actions{display:flex;gap:8px;margin-top:13px}.cf-btn{flex:1;border:1px solid #b3945d;border-radius:9px;padding:11px 6px;background:linear-gradient(#72563b,#493321);color:#fff0cf;font-weight:900;font-size:12px}.cf-btn.primary{background:linear-gradient(#dfbd69,#9c642e);color:#281b0d}.cf-btn:disabled{opacity:.4;filter:grayscale(1)}',
'.cf-pulls{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px;margin-top:12px}.cf-pull{border:1px solid var(--rarity,#92784d);border-radius:10px;background:#111827;padding:9px;text-align:center}.cf-pull .star{font-size:12px;color:#ffdf82}.cf-pull .name{font-size:12px;font-weight:900;margin-top:5px}.cf-pull .meta{font-size:10px;color:#c6b48e;margin-top:3px}',
'.cf-select{width:100%;padding:11px;border:1px solid #9b8054;border-radius:9px;background:#111827;color:#fff0ce;margin-top:10px}.cf-shop{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px}.cf-shop-item{border:1px solid #786548;border-radius:10px;background:#111827;padding:10px}.cf-shop-item b{display:block;font-size:12px;color:#ffe6ad}.cf-shop-item small{display:block;color:#c8b99d;font-size:10px;margin:4px 0 8px}.cf-shop-item button{width:100%;padding:8px;border-radius:8px;border:1px solid #b3945d;background:#8e622f;color:#fff0cf;font-weight:850;font-size:11px}',
'.cf-panel button{cursor:pointer}.cf-panel button:focus-visible{outline:2px solid #fff1b8;outline-offset:2px}.cf-note{font-size:11px;color:#c8bda8;line-height:1.55;margin:10px 3px}'
].join('');
function css(){if(document.getElementById('cf-css'))return;const s=document.createElement('style');s.id='cf-css';s.textContent=CSS;document.head.appendChild(s);}
const fmt=n=>Number(n||0).toLocaleString('vi-VN');
function heroes(){return (state.data?.heroes||[]).filter(h=>!h.deployedInFormation);}
function render(){
 if(!layer||!data)return;
 const f=FACTIONS.find(x=>x.code===factionCode)||FACTIONS[0];
 const profile=state.data?.profile||{};
 const pullCards=lastPulls.map(p=>'<div class="cf-pull" style="--rarity:'+escapeHtml(p.rarityColor||'#92784d')+'"><div class="star">'+('★'.repeat(p.rarity==='SSR'?5:4))+'</div><div class="name">'+escapeHtml(originalName(p.templateCode,p.role,p.name))+'</div><div class="meta">'+escapeHtml(p.factionName||'')+' • '+(p.newHero?'Tướng mới':p.shardsGained?'+'+p.shardsGained+' mảnh':'Trùng tướng')+'</div></div>').join('');
 let content='';
 if(tab==='summon'){
  content='<section class="cf-card"><div class="cf-heading">Triệu Hồi Theo Hệ</div><div class="cf-desc">Chọn một trong năm hệ chính. Mỗi lượt tiêu hao 1 Bảo Thạch Ma Lực và nhận thêm '+data.cardsPerSummon+' Thẻ Anh Hùng. Tỉ lệ tướng 5★: 20%.</div>'
  +'<div class="cf-factions">'+FACTIONS.map(x=>'<button class="cf-faction '+(x.code===factionCode?'active':'')+'" style="--fc:'+x.color+'" data-act="faction" data-code="'+x.code+'"><i>'+x.icon+'</i>'+x.name+'</button>').join('')+'</div>'
  +'<div class="cf-actions"><button class="cf-btn primary" data-act="pull" data-count="1" '+(busy||data.magicCrystals<1?'disabled':'')+'>Triệu hồi ×1 • 1 Bảo Thạch</button>'
  +'<button class="cf-btn" data-act="pull" data-count="10" '+(busy||data.magicCrystals<10?'disabled':'')+'>Triệu hồi ×10 • 10 Bảo Thạch</button></div></section>'
  +(pullCards?'<section class="cf-card"><div class="cf-heading">Kết Quả Triệu Hồi</div><div class="cf-pulls">'+pullCards+'</div></section>':'')
  +'<p class="cf-note">Tướng được thêm trực tiếp vào kho Anh Hùng. Trùng tướng sẽ chuyển thành mảnh theo quy tắc backend.</p>';
 }else if(tab==='transmute'){
  const list=heroes();
  const selected=list.find(h=>String(h.id)===String(selectedHero))||list[0];
  const cost=selected?.rarity==='SSR'?2:1;
  content='<section class="cf-card"><div class="cf-heading">Chuyển Đổi Tướng</div><div class="cf-desc">Chuyển một tướng sang tướng khác cùng hệ và cùng độ hiếm. Giữ nguyên cấp, bậc và sao. Không thể chuyển tướng đang trong đội hình.</div>'
   +'<select class="cf-select" data-select="hero"><option value="">Chọn tướng chưa ra trận</option>'+list.map(h=>'<option value="'+h.id+'" '+(String(h.id)===String(selectedHero)?'selected':'')+'>'+escapeHtml(originalName(h.templateCode,h.role,h.name))+' • '+escapeHtml(h.factionName||h.faction)+' • '+h.stars+'★ Lv.'+h.level+'</option>').join('')+'</select>'
   +(selected?'<div class="cf-desc" style="margin-top:10px">Chi phí: <b>'+cost+' Lệnh Xuyên Không</b> • Hệ '+escapeHtml(selected.factionName||selected.faction)+' • '+selected.stars+'★</div>':'')
   +'<button class="cf-btn primary" style="width:100%;margin-top:12px" data-act="transmute" '+(busy||!selected||data.transmuteOrders<cost?'disabled':'')+'>Chuyển Đổi Ngẫu Nhiên</button></section>'
   +'<p class="cf-note">Tướng đang ra trận bị loại khỏi danh sách. Backend sẽ tự chọn một tướng cùng hệ và cùng độ hiếm; thao tác không thể hoàn tác.</p>';
 }else{
  const entries=data.shop||[];
  content='<section class="cf-card"><div class="cf-heading">Tiệm Hệ • 300 Thẻ Anh Hùng</div><div class="cf-desc">Đổi thẳng một tướng 5★ tự chọn. Số thẻ hiện có: <b>'+fmt(data.heroCards)+'</b>.</div></section><div class="cf-shop">'
   +entries.map(x=>'<article class="cf-shop-item"><b style="color:'+escapeHtml(x.factionColor)+'">'+escapeHtml(x.name)+'</b><small>'+escapeHtml(x.factionName)+' • 5★ • '+fmt(x.cost)+' Thẻ</small><button data-act="buy" data-code="'+escapeHtml(x.templateCode)+'" '+(busy||data.heroCards<x.cost?'disabled':'')+'>Đổi tướng</button></article>').join('')
   +'</div>';
 }
 layer.innerHTML='<header class="cf-top"><div><div class="cf-kicker">NGHI THỨC NGŨ HỆ</div><div class="cf-title">Triệu Hồi Hệ</div></div><button class="cf-close" data-act="close">×</button></header>'
 +'<div class="cf-res"><span>Bảo Thạch Ma Lực<b>'+fmt(data.magicCrystals)+'</b></span><span>Lệnh Xuyên Không<b>'+fmt(data.transmuteOrders)+'</b></span><span>Thẻ Anh Hùng<b>'+fmt(data.heroCards)+'</b></span></div>'
 +'<nav class="cf-tabs"><button class="cf-tab '+(tab==='summon'?'active':'')+'" data-act="tab" data-tab="summon">Triệu Hồi</button><button class="cf-tab '+(tab==='transmute'?'active':'')+'" data-act="tab" data-tab="transmute">Chuyển Đổi</button><button class="cf-tab '+(tab==='shop'?'active':'')+'" data-act="tab" data-tab="shop">Tiệm Hệ</button></nav>'+content;
}
async function load(){data=await GameApi.getFactionSummon();render();}
async function action(fn,success,showResult=true){
 if(busy)return;busy=true;render();
 try{
  const r=await fn();data=r.state||await GameApi.getFactionSummon();lastPulls=r.pulls||[];
  await refreshState();data=r.state||data;
  if(r.message)showToast(r.message);else showToast(success);
 }catch(e){showToast(e.message||'Thao tác Triệu Hồi Hệ thất bại',true);}
 finally{busy=false;render();}
}
export async function openFactionSummon(){
 css();
 if(!layer){layer=document.createElement('section');layer.id='classicFactionSummon';layer.className='cf-panel';document.getElementById('classicRoot').appendChild(layer);
 layer.addEventListener('click',e=>{const b=e.target.closest('[data-act]');if(!b)return;const a=b.dataset.act;
 if(a==='close')closeFactionSummon();
 else if(a==='tab'){tab=b.dataset.tab;lastPulls=[];render();}
 else if(a==='faction'){factionCode=b.dataset.code;render();}
 else if(a==='pull')action(()=>GameApi.factionSummon(factionCode,Number(b.dataset.count)),'Triệu hồi thành công.');
 else if(a==='transmute'){const h=heroes().find(x=>String(x.id)===String(selectedHero));if(h)action(()=>GameApi.transmuteHero(h.id),'Đã chuyển đổi tướng.');}
 else if(a==='buy')action(()=>GameApi.buyFactionHero(b.dataset.code),'Đổi tướng thành công.');
 });
 layer.addEventListener('change',e=>{if(e.target.matches('[data-select="hero"]')){selectedHero=e.target.value;render();}});
 }
 layer.style.display='';lastPulls=[];await refreshState();await load();
}
export function closeFactionSummon(){if(layer)layer.style.display='none';}
