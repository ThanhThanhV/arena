// Classic — Mạo Hiểm: phó bản ngày và Săn Boss thế giới, dùng PvE API thật.
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { playBattle } from './battle.js';

let layer = null;
let overview = null;
let tab = 'dungeons';
let busy = false;

const CSS = [
'.ca-panel{position:absolute;inset:0;z-index:20;overflow:auto;background:radial-gradient(ellipse at 50% 0,#3a2c4c 0,#171626 48%,#090b16 100%);color:#f7ecd5;font-family:system-ui,sans-serif;padding:20px 15px 34px;box-sizing:border-box}',
'.ca-panel *{box-sizing:border-box}.ca-top{display:flex;align-items:center;justify-content:space-between;gap:10px;border-bottom:1px solid #94764b;padding:4px 2px 15px}',
'.ca-kicker{font-size:11px;letter-spacing:3px;color:#d4b978;font-weight:800}.ca-title{font-size:27px;font-weight:950;text-shadow:0 3px 5px #000;margin-top:3px}',
'.ca-close{border:1px solid #a88b57;background:#30243a;color:#fff1d0;border-radius:12px;width:42px;height:42px;font-size:25px;cursor:pointer}',
'.ca-tabs{display:flex;gap:8px;margin:16px 0}.ca-tab{flex:1;border:1px solid #806a4a;border-radius:10px;padding:11px 6px;background:#191b2d;color:#d7c6a3;font-weight:850;cursor:pointer}.ca-tab.active{background:linear-gradient(#e3c271,#9b632e);color:#26190e;border-color:#ffe19a}',
'.ca-card{border:1px solid #816a4b;border-radius:15px;padding:14px;margin:12px 0;background:linear-gradient(145deg,#25243a,#111827);box-shadow:0 8px 18px #0006}',
'.ca-head{display:flex;align-items:flex-start;gap:10px}.ca-icon{font-size:28px;width:46px;height:46px;display:grid;place-items:center;border-radius:12px;background:#0d1424;border:1px solid #9b8054}',
'.ca-name{font-size:16px;font-weight:900;color:#fff1c7}.ca-desc{font-size:11px;color:#c6b48e;line-height:1.5;margin-top:4px}.ca-small{font-size:11px;color:#d9c9a8}',
'.ca-tier{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-top:12px;padding-top:11px;border-top:1px solid #ffffff18}.ca-tier button,.ca-claim{border:1px solid #b3945d;border-radius:9px;padding:9px 10px;background:linear-gradient(#72563b,#493321);color:#fff0cf;font-weight:800;font-size:11px;cursor:pointer}',
'.ca-tier button.primary,.ca-claim{background:linear-gradient(#dfbd69,#9c642e);color:#281b0d}.ca-tier button:disabled,.ca-claim:disabled{opacity:.4;filter:grayscale(1);cursor:not-allowed}',
'.ca-boss{border:1px solid #a77a5a;border-radius:16px;padding:16px;background:linear-gradient(145deg,#482b3c,#171827);box-shadow:0 10px 24px #0007}.ca-boss-title{font-size:19px;font-weight:950;color:#ffe0a1}.ca-boss-sub{font-size:11px;color:#d0bda0;margin-top:4px}',
'.ca-stats{display:grid;grid-template-columns:repeat(3,1fr);gap:7px;margin:14px 0}.ca-stat{border:1px solid #ffffff20;background:#0d1323;border-radius:9px;padding:9px 5px;text-align:center;font-size:10px;color:#bdb6b2}.ca-stat b{display:block;color:#fff0c8;font-size:14px;margin-top:4px}',
'.ca-bar{height:10px;background:#090d19;border-radius:8px;overflow:hidden;border:1px solid #6c5743}.ca-bar i{display:block;height:100%;background:linear-gradient(90deg,#e6a34f,#ef5d4c);width:0}',
'.ca-action{width:100%;border:1px solid #ffe19a;border-radius:11px;padding:13px;background:linear-gradient(#e9c56d,#a66a2c);color:#241509;font-weight:950;font-size:15px;cursor:pointer;margin-top:12px}.ca-action:disabled{opacity:.45;filter:grayscale(1);cursor:wait}',
'.ca-milestone{display:flex;align-items:center;justify-content:space-between;gap:10px;padding:10px 0;border-bottom:1px solid #ffffff18}.ca-milestone:last-child{border-bottom:0}.ca-empty{padding:22px;text-align:center;color:#c7b99d}.ca-panel button:focus-visible{outline:2px solid #fff1b8;outline-offset:3px}'
].join('');

function ensureCss(){
    if(document.getElementById('ca-css'))return;
    const style=document.createElement('style');style.id='ca-css';style.textContent=CSS;document.head.appendChild(style);
}
function fmt(v){return Number(v||0).toLocaleString('vi-VN');}
function render(){
    if(!layer)return;
    if(!overview){layer.innerHTML='<div class="ca-empty">Đang tải dữ liệu Mạo Hiểm...</div>';return;}
    const dungeons=overview.dungeons||[];
    const boss=overview.boss||{};
    const dungeonHtml=dungeons.map(d=>{
        const tiers=(d.tiers||[]).map(t=>'<button class="primary" data-action="dungeon" data-type="'+d.type+'" data-tier="'+t.tier+'" '+(busy||d.usedToday>=d.maxDaily?'disabled':'')+'>'
            +t.label+'<br><span class="ca-small">LC '+fmt(t.recommendedPower)+'</span><br><span class="ca-small">'+t.rewardSummary+'</span></button>').join('');
        return '<article class="ca-card"><div class="ca-head"><div class="ca-icon">'+(d.icon||'⚔')+'</div><div style="flex:1"><div class="ca-name">'+d.name+'</div>'
            +'<div class="ca-desc">'+d.description+'</div><div class="ca-small" style="margin-top:6px">Lượt hôm nay: <b>'+d.usedToday+'/'+d.maxDaily+'</b></div></div></div>'
            +'<div class="ca-tier">'+tiers+'</div></article>';
    }).join('');
    const bossPct=Math.min(100,Number(boss.dailyDamage||0)/Math.max(1,Number(boss.bossHp||1))*100);
    const milestones=(boss.milestones||[]).map(m=>{
        const reward=[m.gold+' vàng',m.gems+' KC',m.tickets?m.tickets+' vé':null,m.bonusItemName].filter(Boolean).join(' • ');
        return '<div class="ca-milestone"><div><b>'+fmt(m.damageThreshold)+' sát thương</b><div class="ca-desc">'+reward+'</div></div>'
            +'<button class="ca-claim" data-action="claim" data-index="'+m.index+'" '+(busy||!m.reached||m.claimed?'disabled':'')+'>'+(m.claimed?'Đã nhận':m.reached?'Nhận thưởng':'Chưa đạt')+'</button></div>';
    }).join('');
    const bossHtml='<section class="ca-boss"><div class="ca-boss-title">'+(boss.name||'Boss Thế Giới')+'</div><div class="ca-boss-sub">'+(boss.title||'Thử thách hàng ngày')+'</div>'
        +'<div class="ca-stats"><div class="ca-stat">Lượt còn<b>'+Math.max(0,Number(boss.maxDailyAttempts||0)-Number(boss.attemptsUsed||0))+'/'+fmt(boss.maxDailyAttempts)+'</b></div>'
        +'<div class="ca-stat">Sát thương hôm nay<b>'+fmtCompact(boss.dailyDamage)+'</b></div><div class="ca-stat">Kỷ lục lượt<b>'+fmtCompact(boss.bestDamage)+'</b></div></div>'
        +'<div class="ca-bar"><i style="width:'+bossPct+'%"></i></div><div class="ca-small" style="margin-top:5px">Tổng sát thương ngày / HP Boss: '+fmt(boss.dailyDamage)+' / '+fmt(boss.bossHp)+'</div>'
        +'<button class="ca-action" data-action="boss" '+(busy||boss.attemptsUsed>=boss.maxDailyAttempts?'disabled':'')+'>⚔ SĂN BOSS • '+Math.max(0,boss.maxDailyAttempts-boss.attemptsUsed)+' lượt</button>'
        +'<div style="margin-top:17px;font-weight:900;color:#ffe0a1">MỐC THƯỞNG SÁT THƯƠNG</div>'+milestones+'</section>';
    layer.innerHTML='<header class="ca-top"><div><div class="ca-kicker">CHIẾN TRƯỜNG HỌC VIỆN</div><div class="ca-title">Mạo Hiểm</div></div><button class="ca-close" data-action="close" aria-label="Đóng">×</button></header>'
        +'<nav class="ca-tabs"><button class="ca-tab '+(tab==='dungeons'?'active':'')+'" data-action="tab" data-tab="dungeons">Phó Bản Ngày</button>'
        +'<button class="ca-tab '+(tab==='boss'?'active':'')+'" data-action="tab" data-tab="boss">Săn Boss</button></nav>'
        +(tab==='dungeons'?(dungeonHtml||'<div class="ca-empty">Không có phó bản.</div>'):bossHtml);
}
async function loadOverview(){overview=await GameApi.getPveOverview();render();}
async function fightDungeon(type,tier){
    if(busy)return;busy=true;render();
    try{
        const report=await GameApi.battleDungeon(type,tier);
        await playBattle(report,{host:document.getElementById('classicRoot'),title:report.stageTitle||'Phó Bản',
            playerName:state.data?.profile?.username||'Bạn',
            onClose:async()=>{await refreshState();await loadOverview();showToast(report.victory?'Vượt phó bản thành công!':'Phó bản thất bại. Lượt đã được sử dụng.');},
            onReplay:async()=>{await refreshState();await fightDungeon(type,tier);}
        });
    }catch(e){showToast(e.message||'Không thể vào phó bản',true);}
    finally{busy=false;render();}
}
async function fightBoss(){
    if(busy)return;busy=true;render();
    try{
        const result=await GameApi.battleWorldBoss();
        await playBattle(result.report,{host:document.getElementById('classicRoot'),title:result.report.stageTitle||'Săn Boss',
            playerName:state.data?.profile?.username||'Bạn',
            onClose:async()=>{await refreshState();await loadOverview();showToast('Lượt này gây '+fmt(result.damageDealt)+' sát thương Boss.');},
            onReplay:async()=>{await refreshState();await fightBoss();}
        });
    }catch(e){showToast(e.message||'Không thể săn Boss',true);}
    finally{busy=false;render();}
}
async function claim(index){
    if(busy)return;busy=true;render();
    try{await GameApi.claimBossMilestone(Number(index));await refreshState();await loadOverview();showToast('Đã nhận mốc thưởng Boss.');}
    catch(e){showToast(e.message||'Không nhận được thưởng',true);}
    finally{busy=false;render();}
}
export async function openAdventure(){
    ensureCss();
    if(!layer){
        layer=document.createElement('section');layer.id='classicAdventure';layer.className='ca-panel';
        document.getElementById('classicRoot').appendChild(layer);
        layer.addEventListener('click',event=>{
            const b=event.target.closest('[data-action]');if(!b)return;
            const action=b.dataset.action;
            if(action==='close')closeAdventure();
            else if(action==='tab'){tab=b.dataset.tab;render();}
            else if(action==='dungeon')fightDungeon(b.dataset.type,Number(b.dataset.tier));
            else if(action==='boss')fightBoss();
            else if(action==='claim')claim(b.dataset.index);
        });
    }
    layer.style.display='';overview=null;render();
    try{await loadOverview();}catch(e){layer.innerHTML='<header class="ca-top"><div class="ca-title">Mạo Hiểm</div><button class="ca-close" data-action="close">×</button></header><div class="ca-empty">Không tải được dữ liệu: '+String(e.message||'Lỗi kết nối')+'</div>';}
}
export function closeAdventure(){if(layer)layer.style.display='none';}
