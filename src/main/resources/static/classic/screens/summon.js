// Classic — Triệu hồi gốc (UICall) + kết quả (UIObtain): 3 loại (Cơ bản / Cao cấp / Tình bạn) theo
// SummonBanner của backend, giá vé / kim cương / điểm tình bạn, đếm bảo hiểm, rương điểm triệu hồi.

import { openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { packIcon } from '../engine/icon-pack.js';
import { modelFor, originalName } from '../core/hero-map.js';
import { GameApi } from '../core/api.js';
import { refreshState, showToast, state, withActionLock } from '../core/state.js';

const ICON = '/classic-game/res/icon/';
const RARITY_STARS = { R: 3, SR: 4, SSR: 5, UR: 5 };
const RARITY_CARD = { R: 2, SR: 3, SSR: 4, UR: 5 };
const FACTION_RACE = { SCIENCE: 'common_33.png', MAGIC: 'common_34.png', COMBAT: 'common_35.png', DEMON: 'common_36.png', DIVINE: 'common_37.png', CHAOS: 'common_32.png' };
const BANNERS = [
    { code: 'NORMAL', btn: 'Button_select', text: 'Text_nomel_call', label: 'Cơ bản', timer: 'Text_times' },
    { code: 'PREMIUM', btn: 'Button_select_high', text: 'Text_high_call', label: 'Cao cấp', timer: 'Text_times_high' },
    { code: 'FRIENDSHIP', btn: 'Button_select_friend', text: 'Text_friend_call', label: 'Tình bạn', timer: null },
];
const fmt = (n) => Number(n || 0).toLocaleString('vi-VN');
const hms = (sec) => {
    const s = Math.max(0, Math.floor(sec));
    return [Math.floor(s / 3600), Math.floor((s % 3600) / 60), s % 60].map(v => String(v).padStart(2, '0')).join(':');
};

function setIcon(el, key, size = 60) {
    if (!el) return;
    el.style.backgroundImage = '';
    el.innerHTML = packIcon(key, size) || '';
    el.querySelectorAll('img').forEach(i => { i.style.width = '100%'; i.style.height = '100%'; });
}

/** Giá 1 / 10 lượt của một loại triệu hồi theo SummonInfoDto. */
function costOf(info, code, count) {
    if (code === 'NORMAL') {
        if (count === 1 && info.freeNormalAvailable) return { key: 'cur:NORMAL_TICKET', num: 0, free: true, have: info.normalTickets };
        return { key: 'cur:NORMAL_TICKET', num: count, have: info.normalTickets };
    }
    if (code === 'PREMIUM') {
        if (count === 1 && info.freePremiumAvailable) return { key: 'cur:TICKET', num: 0, free: true, have: info.premiumTickets };
        if (info.premiumTickets >= count) return { key: 'cur:TICKET', num: count, have: info.premiumTickets };
        return { key: 'cur:GEMS', num: count === 1 ? info.premiumGemCostSingle : info.premiumGemCostTen, have: info.gems };
    }
    return { key: 'cur:FRIENDSHIP', num: info.friendshipCostPerPull * count, have: info.friendshipPoints };
}

export async function openSummon() {
    const ui = await openHvbvScreen('UICall', { touchClose: false });
    let banner = 'PREMIUM';
    let info = null;
    ['Button_recommend', 'Button_mark', 'Button_gift', 'Panel_gift_effect', 'ListView_choose', 'CheckBox_jump', 'Image_call_title',
        'Text_call_num', 'Text_2', 'Imaget_call_one_show', 'Imaget_call_ten_show', 'Image_sale'].forEach(n => ui.all(n).forEach(e => ui.hide(e)));
    ui.all('Button_back').forEach(b => ui.click(b, () => { clearInterval(timer); ui.close(); }));
    BANNERS.forEach(b => {
        ui.text(b.text, b.label);
        ui.click(b.btn, () => { banner = b.code; draw(); });
    });
    ui.text('Text_call_ten', 'Triệu hồi 10');
    ui.text('Text_friend_recruit10', 'Triệu hồi 1');
    ui.click('Button_call_one', () => pull(1));
    ui.click('Button_call_ten', () => pull(10));
    ui.click('Button_box', () => withActionLock(async () => {
        if (!info || info.summonPoints < info.summonPointsGoal) { showToast(`Cần ${fmt(info?.summonPointsGoal)} điểm triệu hồi để mở rương.`, true); return; }
        try {
            const r = await GameApi.redeemSummonPoints();
            await refreshState();
            await showObtain(r, null);
            await load();
        } catch (e) { showToast(e.message || 'Không đổi được', true); }
    }));

    async function load() {
        info = await GameApi.getSummonInfo();
        info.t0 = performance.now();
        draw();
    }

    function draw() {
        if (!info) return;
        BANNERS.forEach(b => {
            const btn = ui.el(b.btn);
            if (btn) btn.style.filter = b.code === banner ? 'brightness(1.2) drop-shadow(0 0 8px #ffd36b)' : 'brightness(.75)';
        });
        // vật phẩm đang có
        const one = costOf(info, banner, 1);
        const ten = costOf(info, banner, 10);
        const exp = ui.el('Image_expends');
        if (exp) {
            setIcon(exp.querySelector('[data-n="Image_expends_icon"]'), one.key);
            const t = exp.querySelector('[data-n="Text_expends_num"]');
            if (t) t.textContent = fmt(one.have);
        }
        [['Imaget_call_one_bg', one], ['Imaget_call_ten_bg', ten]].forEach(([n, c]) => {
            const box = ui.el(n);
            if (!box) return;
            setIcon(box.querySelector('[data-n="Image_expends_icon"]'), c.key, 50);
            const t = box.querySelector('[data-n="Text_cost_num"]');
            if (t) t.textContent = c.free ? 'Miễn phí' : fmt(c.num);
        });
        ui.text('Text_1', banner === 'NORMAL' ? 'Triệu hồi ngẫu nhiên tướng 3~5 sao'
            : banner === 'PREMIUM' ? 'Tỉ lệ cao ra tướng 5 sao' : 'Dùng điểm tình bạn để triệu hồi');
        // bảo hiểm cao cấp
        const left = Math.max(0, (info.pityThreshold || 0) - (info.pityCounter || 0));
        ui.show('Panel_first_reward', banner === 'PREMIUM' && info.pityThreshold > 0);
        ui.text('Text_first_reward_times', String(left));
        ui.text('Text_first_reward_des_1', 'lần nữa chắc chắn ra');
        ui.text('Text_first_hero_star', '5');
        ui.text('Text_first_reward_des_2', 'sao');
        // rương điểm triệu hồi
        ui.text('Text_rate', `${fmt(info.summonPoints)}/${fmt(info.summonPointsGoal)}`);
        const full = ui.el('Image_boxfull');
        if (full) full.style.clipPath = `inset(${100 - Math.min(100, (info.summonPoints / Math.max(1, info.summonPointsGoal)) * 100)}% 0 0 0)`;
        tick();
    }

    function tick() {
        if (!info) return;
        const passed = (performance.now() - info.t0) / 1000;
        const rest = Math.max(0, info.secondsUntilFreeReset - passed);
        BANNERS.forEach(b => {
            if (!b.timer) return;
            const free = b.code === 'NORMAL' ? info.freeNormalAvailable : info.freePremiumAvailable;
            ui.text(b.timer, free ? 'Có lượt miễn phí' : `${hms(rest)} sau miễn phí`);
        });
    }
    const timer = setInterval(tick, 1000);

    async function pull(count) {
        let again = false;
        await withActionLock(async () => {
            const c = costOf(info, banner, count);
            if (!c.free && c.have < c.num) { showToast('Không đủ ' + ({ 'cur:NORMAL_TICKET': 'vé triệu hồi', 'cur:TICKET': 'vé cao cấp', 'cur:GEMS': 'kim cương', 'cur:FRIENDSHIP': 'điểm tình bạn' }[c.key] || 'tài nguyên'), true); return; }
            try {
                const r = await GameApi.summon(count, banner);
                await refreshState();
                again = (await showObtain(r, count)) === 'again';
                await load();
            } catch (e) {
                showToast(e.message || 'Không triệu hồi được', true);
            }
        });
        if (again) pull(count);
    }

    async function showObtain(result, count) {
        const pulls = result.pulls || [];
        const o = await openHvbvScreen('UIObtain', { touchClose: false });
        const many = pulls.length > 1;
        o.show('Panel_ten', many);
        o.show('Panel_one', !many);
        o.hide('Text_tips');
        o.hide('Panel_cost');
        o.text('Text_again', count ? `Thêm ${count} lần` : 'Tiếp');
        o.show('Button_again', !!count);
        const cards = many ? Array.from({ length: 10 }, (_, i) => o.el(`Panel_card_${i + 1}`)) : [o.el('Panel_card')];
        cards.forEach((card, i) => {
            if (!card) return;
            const p = pulls[i];
            card.classList.toggle('hvu-hide', !p);
            if (!p) return;
            const q = (n) => card.querySelector(`[data-n="${n}"]`);
            const model = modelFor(p.templateCode, p.role).replace('sanim_', '');
            const stars = RARITY_STARS[p.rarity] ?? 4;
            const qb = q('Image_quality_bg'); if (qb) qb.style.backgroundImage = `url('${ICON}CallCard/quality_${RARITY_CARD[p.rarity] ?? 3}.png')`;
            const hero = q('Image_hero'); if (hero) hero.style.backgroundImage = `url('${ICON}HeroRewardHead/herorewardhead_${model}.png')`;
            const race = q('Image_race_type'); if (race) race.style.backgroundImage = `url('${uiTex(FACTION_RACE[p.faction] || 'common_33.png')}')`;
            const nm = q('Text_hero_name');
            if (nm) nm.textContent = originalName(p.templateCode, p.role, p.name) + (p.newHero ? ' (Mới)' : (p.shardsGained ? ` +${p.shardsGained} mảnh` : ''));
            for (let k = 1; k <= 5; k++) { const sp = q(`Panel_star_${k}`); if (sp) sp.classList.toggle('hvu-hide', k !== stars); }
            const more = q('Image_more'); if (more) more.classList.add('hvu-hide');
            // lật bài lần lượt
            card.style.transition = 'transform .35s ease-out, opacity .35s';
            card.style.opacity = '0';
            card.style.transform = 'scale(.6)';
            setTimeout(() => { card.style.opacity = '1'; card.style.transform = ''; }, 120 + i * 140);
        });
        await new Promise(resolve => {
            o.click('Button_sure', () => { o.close(); resolve(); });
            o.click('Button_again', () => { o.close(); resolve('again'); });
        });
    }

    await load();
    return ui;
}
