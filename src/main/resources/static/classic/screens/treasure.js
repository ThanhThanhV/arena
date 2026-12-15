// Classic — Tầm Bảo (UILucky), dùng vòng quay và phần thưởng từ TreasureHuntService.
import { GameApi } from '../core/api.js';
import { escapeHtml, fmtCompact, showToast } from '../core/state.js';

let layer=null, data=null, mode='normal', busy=false, lastHits=[], timer=null, opened=false;
const CSS=[
'.cz-panel{position:absolute;inset:0;z-index:25;overflow:auto;background:radial-gradient(ellipse at 50% 0,#49324d 0,#19182b 48%,#090b16 100%);color:#f8edcf;font-family:system-ui,sans-serif;padding:19px 14px 32px;box-sizing:border-box}',
'.cz-panel *{box-sizing:border-box}.cz-top{display:flex;align-items:center;justify-content:space-between;border-bottom:1px solid #98794e;padding:3px 2px 14px}.cz-kicker{font-size:10px;letter-spacing:3px;color:#e3c27b;font-weight:900}.cz-title{font-size:27px;font-weight:950}.cz-close{width:40px;height:40px;border:1px solid #aa8c5d;border-radius:11px;background:#30243a;color:#fff;font-size:24px;cursor:pointer}',
'.cz-res{display:flex;gap:7px;margin:13px 0}.cz-res span{flex:1;background:#101627;border:1px solid #796346;border-radius:9px;padding:9px 5px;text-align:center;font-size:11px;color:#d7c6a3}.cz-res b{display:block;color:#fff0c8;font-size:15px;margin-top:3px}',
'.cz-tabs{display:flex;gap:8px;margin:14px 0}.cz-tab{flex:1;padding:11px 5px;border:1px solid #816b4b;border-radius:10px;background:#191b2d;color:#d8c9a9;font-weight:900}.cz-tab.active{background:linear-gradient(#e6c675,#99622f);color:#26190d;border-color:#ffe19a}',
'.cz-wheel{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:7px;padding:12px;border:1px solid #9b8054;border-radius:15px;background:linear-gradient(145deg,#332743,#101727);box-shadow:0 10px 24px #0007}',
'.cz-slot{min-height:86px;border:1px solid #7e6b53;border-radius:10px;background:linear-gradient(#323047,#171c2d);display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:6px 3px;position:relative}.cz-slot.hit{border:2px solid #ffe37d;box-shadow:0 0 16px #ffcf5d;background:linear-gradient(#71552f,#31253b)}.cz-slot .ic{font-size:23px}.cz-slot .nm{font-size:10px;line-height:1.3;color:#f3e5c9;margin-top:5px}.cz-slot .idx{position:absolute;top:3px;left:5px;font-size:9px;color:#b9a47e}',
'.cz-luck{margin:15px 0;border:1px solid #826b4c;border-radius:13px;background:#101627;padding:13px}.cz-luck-head{display:flex;justify-content:space-between;font-size:12px;color:#e7d4ac;font-weight:800}.cz-bar{height:13px;border-radius:8px;background:#070b15;border:1px solid #766044;overflow:hidden;margin:9px 0}.cz-bar i{display:block;height:100%;background:linear-gradient(90deg,#a65bde,#f2c45e);width:0}.cz-ms{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:5px}.cz-ms button{padding:7px 2px;border:1px solid #80694a;border-radius:8px;background:#24243a;color:#e4d4b5;font-size:10px}.cz-ms button.ready{background:linear-gradient(#e5c16b,#98602e);color:#25190d}.cz-ms button:disabled{opacity:.5}',
'.cz-controls{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:13px}.cz-action{padding:13px 6px;border:1px solid #ffe19a;border-radius:11px;background:linear-gradient(#e7c46d,#9e642e);color:#26180b;font-weight:950;font-size:13px}.cz-action.alt{border-color:#927b59;background:linear-gradient(#49405a,#28263c);color:#f1dfbd}.cz-action:disabled,.cz-ms button:disabled{opacity:.42;filter:grayscale(1)}',
'.cz-history{margin-top:14px;border:1px solid #6d5a43;border-radius:12px;background:#101627;padding:12px}.cz-history h3{font-size:13px;margin:0 0 8px;color:#f0d69b}.cz-history p{font-size:11px;color:#c6bba6;margin:6px 0;border-bottom:1px solid #ffffff12;padding-bottom:5px}.cz-hint{font-size:11px;color:#c8bda8;line-height:1.55;margin:12px 3px}.cz-panel button{cursor:pointer}.cz-panel button:focus-visible{outline:2px solid #fff1b8;outline-offset:2px}'
].join('');
function css(){if(document.getElementById('cz-css'))return;const s=document.createElement('style');s.id='cz-css';s.textContent=CSS;document.head.appendChild(s);}
const fmt=n=>Number(n||0).toLocaleString('vi-VN');
function slots(){return mode==='premium'?(data?.premiumWheel||[]):(data?.normalWheel||[]);}
function render(){
 if(!layer||!data)return;
 const tickets=mode==='premium'?data.premiumTickets:data.normalTickets;
 const currency=mode==='premium'?data.gems:data.gold;
 const unit=mode==='premium'?data.premiumGemCost:data.normalGoldCost;
 const cost1=Math.max(0,1-tickets)*unit, cost10=Math.max(0,10-tickets)*unit;
 const can1=tickets>=1||currency>=cost1, can10=tickets>=10||currency>=cost10;
 const wheel=slots().map((s,i)=>'<div class="cz-slot '+(lastHits.includes(i)?'hit':'')+'"><span class="idx">'+(i+1)+'</span><span class="ic">'+escapeHtml(s.icon)+'</span><span class="nm">'+escapeHtml(s.label)+'</span></div>').join('');
 const ms=(data.milestones||[]).map(m=>'<button class="'+(m.claimable?'ready':'')+'" data-act="claim" data-index="'+m.index+'" '+(busy||!m.claimable?'disabled':'')+'><b>'+m.luckRequired+'</b><br>'+(m.claimed?'Đã nhận':m.claimable?'Nhận':'May mắn')+'</button>').join('');
 const history=(data.history||[]).map(h=>'<p>'+escapeHtml(h)+'</p>').join('');
 layer.innerHTML='<header class="cz-top"><div><div class="cz-kicker">KHO BÁU HỌC VIỆN</div><div class="cz-title">Tầm Bảo</div></div><button class="cz-close" data-act="close">×</button></header>'
 +'<div class="cz-res"><span>Vé thường<b>'+fmt(data.normalTickets)+'</b></span><span>Vé cao cấp<b>'+fmt(data.premiumTickets)+'</b></span><span>Kim cương<b>'+fmtCompact(data.gems)+'</b></span><span>Vàng<b>'+fmtCompact(data.gold)+'</b></span></div>'
 +'<nav class="cz-tabs"><button class="cz-tab '+(mode==='normal'?'active':'')+'" data-act="mode" data-mode="normal">Vòng Thường</button><button class="cz-tab '+(mode==='premium'?'active':'')+'" data-act="mode" data-mode="premium">Vòng Cao Cấp</button></nav>'
 +'<section class="cz-wheel">'+wheel+'</section>'
 +'<section class="cz-luck"><div class="cz-luck-head"><span>ĐIỂM MAY MẮN</span><span>'+fmt(data.luck)+' / '+fmt(data.luckMax)+'</span></div><div class="cz-bar"><i style="width:'+Math.min(100,data.luck/Math.max(1,data.luckMax)*100)+'%"></i></div><div class="cz-ms">'+ms+'</div></section>'
 +'<div class="cz-controls"><button class="cz-action" data-act="spin" data-count="1" '+(busy||!can1?'disabled':'')+'>Tầm Bảo ×1<br><small>'+ (tickets>=1?'Dùng 1 vé':fmt(cost1)+' '+(mode==='premium'?'KC':'Vàng'))+'</small></button>'
 +'<button class="cz-action" data-act="spin" data-count="10" '+(busy||!can10?'disabled':'')+'>Tầm Bảo ×10<br><small>'+(tickets>=10?'Dùng 10 vé':fmt(cost10)+' '+(mode==='premium'?'KC':'Vàng'))+'</small></button></div>'
 +'<button class="cz-action alt" style="width:100%;margin-top:9px" data-act="refresh" '+(busy?'disabled':'')+'>'+(data.freeRefreshAvailable?'Làm mới vòng quay miễn phí':'Làm mới vòng quay • '+fmt(data.paidRefreshGems)+' KC')+'</button>'
 +'<p class="cz-hint">Mỗi lượt Tầm Bảo tăng điểm May Mắn. Đạt mốc sẽ mở rương thưởng. Vòng quay làm mới miễn phí theo thời gian hoặc dùng Kim Cương.</p>'
 +'<section class="cz-history"><h3>LỊCH SỬ TẦM BẢO</h3>'+(history||'<p>Chưa có lượt Tầm Bảo.</p>')+'</section>';
}
async function load(){data=await GameApi.getTreasure();render();}
async function spin(count){
 if(busy)return;busy=true;render();
 try{const r=await GameApi.spinTreasure(mode==='premium',count);data=r.state;lastHits=r.hitIndexes||[];render();showToast((r.rewards||[]).join(' • '));}
 catch(e){showToast(e.message||'Tầm Bảo thất bại',true);}
 finally{busy=false;render();}
}
async function mutate(fn,success){
 if(busy)return;busy=true;render();
 try{data=await fn();lastHits=[];showToast(success); }
 catch(e){showToast(e.message||'Thao tác thất bại',true);}
 finally{busy=false;render();}
}
export async function openTreasure(){
 css();
 if(!layer){layer=document.createElement('section');layer.id='classicTreasure';layer.className='cz-panel';document.getElementById('classicRoot').appendChild(layer);
 layer.addEventListener('click',e=>{const b=e.target.closest('[data-act]');if(!b)return;const a=b.dataset.act;
 if(a==='close')closeTreasure();else if(a==='mode'){mode=b.dataset.mode;lastHits=[];render();}
 else if(a==='spin')spin(Number(b.dataset.count));else if(a==='refresh')mutate(()=>GameApi.refreshTreasure(),'Đã làm mới hai vòng quay.');
 else if(a==='claim')mutate(()=>GameApi.claimTreasureMilestone(Number(b.dataset.index)),'Đã nhận rương May Mắn.');
 });}
 layer.style.display='';lastHits=[];await load();
 if(timer)clearInterval(timer);
 timer=setInterval(()=>{if(!layer||layer.style.display==='none'||!data)return;if(!data.freeRefreshAvailable&&data.secondsToFreeRefresh>0){data.secondsToFreeRefresh=Math.max(0,data.secondsToFreeRefresh-1);if(data.secondsToFreeRefresh===0)data.freeRefreshAvailable=true;render();}},1000);
}
export function closeTreasure(){if(layer)layer.style.display='none';if(timer){clearInterval(timer);timer=null;}}
