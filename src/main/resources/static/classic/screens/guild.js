// Classic — Bang Hội. Dùng màn nền UIGuildHome/UIGuildHall gốc, dữ liệu và mutation từ GuildApi.
import { openHvbvScreen } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { playBattle } from './battle.js';

const fmt = (v) => Number(v || 0).toLocaleString('vi-VN');
const esc = (v) => String(v ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
let activeUi = null;

const CSS = [
'.cg-overlay{position:absolute;left:22px;top:150px;width:676px;height:980px;z-index:40;box-sizing:border-box;overflow:auto;padding:16px;color:#f8e9c5;background:linear-gradient(145deg,rgba(35,25,45,.97),rgba(12,18,34,.98));border:3px solid #b58b4b;border-radius:16px;box-shadow:0 8px 28px #000b;font:18px system-ui,sans-serif}',
'.cg-overlay *{box-sizing:border-box}.cg-head{display:flex;justify-content:space-between;align-items:center;border-bottom:1px solid #9a7747;padding-bottom:12px;margin-bottom:12px}',
'.cg-title{font-size:28px;font-weight:900;color:#ffe6a5;text-shadow:0 2px 4px #000}.cg-close{background:#57333a;border:1px solid #d3a56c;color:#fff;border-radius:8px;font-size:24px;width:42px;height:42px}',
'.cg-card{background:linear-gradient(135deg,#3b3049,#1b2439);border:1px solid #90744d;border-radius:12px;padding:12px;margin:10px 0}',
'.cg-row{display:flex;gap:8px;flex-wrap:wrap;align-items:center}.cg-muted{color:#c8b99d;font-size:14px}.cg-stat{color:#ffe7a2;font-weight:800}',
'.cg-btn{border:1px solid #e3c17a;border-radius:9px;padding:10px 12px;background:linear-gradient(#b88743,#744526);color:#fff7df;font-weight:800;font-size:16px;cursor:pointer}',
'.cg-btn:disabled{opacity:.45;filter:grayscale(1)}.cg-input{width:100%;padding:11px;border:1px solid #9c8058;border-radius:8px;background:#101729;color:#fff;font-size:17px;margin:5px 0}',
'.cg-list{display:grid;gap:8px}.cg-offer{display:flex;align-items:center;justify-content:space-between;gap:10px}.cg-small{font-size:13px;color:#d4c4a4}.cg-section{font-weight:900;color:#f4d38b;margin:14px 0 6px}',
'.cg-error{color:#ffaaa0}.cg-tech{display:grid;grid-template-columns:1fr 1fr;gap:8px}'
].join('');

function ensureCss(){
 if(document.getElementById('cg-css')) return;
 const s=document.createElement('style');s.id='cg-css';s.textContent=CSS;document.head.appendChild(s);
}
function button(label, action, disabled=false){
 const b=document.createElement('button');b.className='cg-btn';b.textContent=label;b.disabled=disabled;
 b.addEventListener('click',action);return b;
}
function card(html){const d=document.createElement('section');d.className='cg-card';d.innerHTML=html;return d;}

export async function openGuild(){
 if(activeUi) { activeUi.close(); activeUi=null; }
 ensureCss();
 const overview=await GameApi.getGuildOverview();
 const ui=await openHvbvScreen(overview.inGuild?'UIGuildHall':'UIGuildHome',{touchClose:false});
 activeUi=ui;
 ui.all('Button_back').forEach(b=>ui.click(b,()=>closeGuild()));
 const panel=document.createElement('div');panel.className='cg-overlay';ui.root.appendChild(panel);
 const close=()=>closeGuild();
 const header=(title)=>'<header class="cg-head"><div><div class="cg-muted">HỌC VIỆN • LIÊN MINH</div><div class="cg-title">'+esc(title)+'</div></div><button class="cg-close" data-cg-close>×</button></header>';
 panel.addEventListener('click',e=>{if(e.target.closest('[data-cg-close]'))close();});
 if(overview.inGuild) renderGuild(panel,ui,overview);
 else renderDirectory(panel,overview);
 return ui;
}

async function reload(panel,ui){
 const data=await GameApi.getGuildOverview();
 panel.innerHTML='';
 if(data.inGuild) renderGuild(panel,ui,data); else renderDirectory(panel,data);
}
function renderDirectory(panel,ov){
 panel.innerHTML=headerHtml('Bang Hội')+
 '<section class="cg-card"><div class="cg-section">Thành lập Bang Hội</div><div class="cg-muted">Chi phí: '+fmt(ov.createCostGold)+' vàng • Tên từ 2–30 ký tự</div>'+
 '<input class="cg-input" id="cg-name" maxlength="30" placeholder="Tên Bang Hội">'+
 '<input class="cg-input" id="cg-notice" maxlength="180" placeholder="Thông báo Bang Hội">'+
 '<button class="cg-btn" data-create>Thành lập</button></section>'+
 '<div class="cg-section">Danh sách Bang Hội</div><div class="cg-list" id="cg-directory"></div>';
 const list=panel.querySelector('#cg-directory');
 (ov.directory||[]).forEach(g=>{
  const c=card('<div class="cg-row"><b>'+esc(g.bannerIcon)+' '+esc(g.name)+'</b><span class="cg-stat">Lv.'+g.level+'</span></div>'+
   '<div class="cg-muted">Thành viên '+g.memberCount+'/'+g.maxMembers+' • Boss '+g.bossStage+'</div><div>'+esc(g.notice||'')+'</div>');
  c.appendChild(button('Gia nhập',async()=>withActionLock(async()=>{
   try{await GameApi.joinGuild(g.id);await refreshState();await reload(panel,activeUi);showToast('Đã gia nhập '+g.name);}
   catch(e){showToast(e.message||'Không thể gia nhập Bang',true);}
  }),g.memberCount>=g.maxMembers));
  list.appendChild(c);
 });
 panel.querySelector('[data-create]').onclick=()=>withActionLock(async()=>{
  const name=panel.querySelector('#cg-name').value.trim(),notice=panel.querySelector('#cg-notice').value.trim();
  if(name.length<2||name.length>30){showToast('Tên Bang Hội phải từ 2 đến 30 ký tự.',true);return;}
  try{await GameApi.createGuild(name,'⚔️',notice);await refreshState();await reload(panel,activeUi);showToast('Thành lập Bang Hội thành công');}
  catch(e){showToast(e.message||'Không thể tạo Bang Hội',true);}
 });
}
function headerHtml(title){return '<header class="cg-head"><div><div class="cg-muted">HỌC VIỆN • LIÊN MINH</div><div class="cg-title">'+esc(title)+'</div></div><button class="cg-close" data-cg-close>×</button></header>';}
function renderGuild(panel,ui,ov){
 const g=ov.currentGuild,m=ov.memberStatus;
 panel.innerHTML=headerHtml(g.name)+
 '<section class="cg-card"><div class="cg-row"><span class="cg-stat">Lv.'+g.level+'</span><span>Thành viên '+g.memberCount+'/'+g.maxMembers+'</span><span>Xu Bang: <b>'+fmt(ov.guildCoins)+'</b></span></div>'+
 '<div class="cg-muted">Hội trưởng: '+esc(m.roleTitle)+' • Đóng góp: '+fmt(m.totalContribution)+'</div>'+
 '<div class="cg-muted">EXP Bang: '+fmt(g.exp)+'/'+fmt(g.nextLevelExp)+' • '+esc(g.notice||'')+'</div></section>';
 const actions=card('<div class="cg-section">Hoạt động Bang Hội</div><div class="cg-row" id="cg-actions"></div>');
 panel.appendChild(actions);
 const a=actions.querySelector('#cg-actions');
 a.append(button(m.checkedInToday?'Đã điểm danh':'Điểm danh (+60 Xu)',()=>mutate(async()=>{const r=await GameApi.guildCheckIn();showToast(r.message);},panel,ui),m.checkedInToday));
 a.append(button('Cống hiến vàng ('+fmt(m.goldDonateCost)+')',()=>mutate(async()=>{const r=await GameApi.guildDonate('GOLD');showToast(r.message);},panel,ui),m.donationsUsedToday>=m.dailyDonateLimit));
 a.append(button('Cống hiến KC ('+fmt(m.gemDonateCost)+')',()=>mutate(async()=>{const r=await GameApi.guildDonate('GEMS');showToast(r.message);},panel,ui),m.donationsUsedToday>=m.dailyDonateLimit));
 a.append(button('Đánh Boss ('+(m.dailyBossLimit-m.bossAttemptsUsedToday)+' lượt)',()=>boss(panel,ui),m.bossAttemptsUsedToday>=m.dailyBossLimit));
 const tech=card('<div class="cg-section">Nghiên cứu Bang Hội</div><div class="cg-tech" id="cg-tech"></div>');
 panel.appendChild(tech);
 const tg=tech.querySelector('#cg-tech');
 (ov.techs||[]).forEach(t=>{
  tg.append(button(t.icon+' '+t.roleName+' • Lv.'+t.level+'/'+t.maxLevel+' • '+fmt(t.upgradeCostCoins)+' Xu',()=>mutate(()=>GameApi.upgradeGuildTech(t.role),panel,ui),!t.canUpgrade));
 });
 const shop=card('<div class="cg-section">Tiệm Bang Hội</div><div class="cg-list" id="cg-shop"></div>');
 panel.appendChild(shop);
 const sl=shop.querySelector('#cg-shop');
 (ov.shopOffers||[]).forEach(o=>{
  const row=card('<div class="cg-offer"><div><b>'+esc(o.icon)+' '+esc(o.name)+'</b><div class="cg-small">'+esc(o.description||'')+'</div></div><span class="cg-stat">'+fmt(o.price)+' Xu</span></div>');
  row.append(button(o.purchased?'Đã mua':'Đổi',()=>mutate(async()=>{const r=await GameApi.buyGuildShopOffer(o.code);showToast(r.message||'Đổi thành công');},panel,ui),o.purchased||ov.guildCoins<o.price));
  sl.appendChild(row);
 });
 const foot=card('<div class="cg-row"><span class="cg-muted">Đã dùng '+m.donationsUsedToday+'/'+m.dailyDonateLimit+' lượt cống hiến • Boss '+m.bossAttemptsUsedToday+'/'+m.dailyBossLimit+'</span></div>');
 foot.append(button('Rời Bang Hội',()=>withActionLock(async()=>{
  if(!confirm('Mày chắc chắn muốn rời Bang Hội?'))return;
  try{await GameApi.leaveGuild();await refreshState();await reload(panel,ui);showToast('Đã rời Bang Hội');}
  catch(e){showToast(e.message||'Không thể rời Bang',true);}
 }),false));
 panel.appendChild(foot);
}
async function mutate(fn,panel,ui){
 await withActionLock(async()=>{try{await fn();await refreshState();await reload(panel,ui);}catch(e){showToast(e.message||'Thao tác thất bại',true);}});
}
async function boss(panel,ui){
 await withActionLock(async()=>{
  try{
   const r=await GameApi.battleGuildBoss();
   await playBattle(r.report,{host:document.getElementById('classicRoot'),title:'Boss Bang Hội • Cấp '+r.bossStage,playerName:state.data?.profile?.username||'Bạn',enemyName:'Boss Bang Hội',
    onClose:async()=>{await refreshState();await reload(panel,ui);showToast('Gây '+fmt(r.damageDealt)+' sát thương • '+(r.bossDefeated?'Đã hạ Boss!':'Boss còn '+fmt(r.bossHpRemaining)+' HP'));}});
  }catch(e){showToast(e.message||'Không thể đánh Boss Bang',true);}
 });
}
export function closeGuild(){
 if(activeUi){activeUi.close();activeUi=null;}
}
