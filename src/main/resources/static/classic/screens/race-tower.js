// Classic — Tháp Hệ gốc (UITowerRace CSB gốc) theo racetower_pb:
// TAB_RaceTowerOpen (Race 2..6), TAB_ClimbTower Type 2..6 (1.000 tầng/tháp), quái TAB_MonsterEX,
// thưởng mốc TAB_StageClear Type 12..16 — API /api/original/race-towers/**.
import { itemCell, mountItem, openHvbvScreen, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { fmtCompact, refreshState, showToast, state } from '../core/state.js';
import { openRuleModal } from '../core/confirm.js';
import { playBattle } from './battle.js';
import { openRankDetail } from './rank.js';
import { openStageClearBox } from './stage-clear-box.js';
import { openVideo } from './video.js';

// Luật 101 (Tháp Phe) & Luật 103 (Thưởng thêm Tháp Phe) — TAB_Rule[101, 103]
const RACE_TOWER_RULE_SECTIONS = [
    {
        heading: 'Quy tắc Tháp Phe (Luật 101)',
        lines: [
            '1. Nhân vật người chơi đạt đến cấp 140 mở khiêu chiến Tháp Phe.',
            '2. Trong Tháp Phe chỉ có thể ra trận anh hùng phe mình và anh hùng phe Hỗn Loạn.',
            '3. Trong Tháp Phe không cần viện quân ra trận, cũng không có càn quét.',
            '4. Tháp Phe luân phiên mở theo lịch tuần (bản đơn mở tự do 7 ngày khi đủ cấp 140 — Quy ước Q12), mỗi ngày thắng tối đa 15 tầng (thua không mất lượt).',
            '5. Trong Tháp Phe có thể nhận vật liệu khắc ấn Thánh Văn và thưởng mốc từng phe.',
        ],
    },
    {
        heading: 'Thưởng thêm Tháp Phe (Luật 103)',
        lines: [
            '1. Số tầng vượt ải đạt yêu cầu có thể nhận 1 lần thưởng thêm theo từng mốc.',
            '2. Thưởng và tiến độ các Tháp Phe khác nhau sẽ tính toán hoàn toàn độc lập.',
        ],
    },
];

const HEAD = '/classic-game/res/icon/HeroHead/herohead_';
const ITEM_ICON = '/classic-game/res/icon/Item/item_';
const RACE_BG_TEX = '/classic-game/res/icon/UITowerRace/ui_towerrace_';

// Thứ tự icon hệ gốc (HeroRace 1..7)
const RACE_ICONS = {
    1: 'common_33.png',
    2: 'common_34.png',
    3: 'common_35.png',
    4: 'common_36.png',
    5: 'common_37.png',
    6: 'common_32.png',
    7: 'common_382.png',
};

// UITowerRace.lua:43 — bgs = {1, 3, 5, 7, 9} cho RaceType 2..6 (+1 khi đã vượt tầng)
const FLOOR_BG_BASE = { 2: 1, 3: 3, 4: 5, 5: 7, 6: 9 };
const ROAD_TITLES = {
    2: 'Đường Khoa Học',
    3: 'Đường Ma Pháp',
    4: 'Đường Chiến Đấu',
    5: 'Đường Thần Minh',
    6: 'Đường Ác Ma',
};
const HERO_RACE_NAMES = {
    1: 'Khoa Học',
    2: 'Ma Pháp',
    3: 'Chiến Đấu',
    4: 'Thần Minh',
    5: 'Ác Ma',
};

const fmt = (v) => Number(v || 0).toLocaleString('vi-VN');
const awardText = (award) => (award || []).slice(0, 6).map(a => `${a.name} ×${fmt(a.count)}`).join(' • ') || 'không có vật phẩm';

let activeUi = null;
let currentRaceType = 2;
let detail = null;
let busy = false;
let raceRun = 0;
let onCloseCb = null;

function itemIconUrl(it) {
    const iconId = Number(it?.icon || it?.itemId || 0);
    return `${ITEM_ICON}${iconId}.png`;
}

function renderRaceTower() {
    if (!activeUi) return;
    const ui = activeUi;
    const info = detail?.info;
    const highest = Number(info?.floor || 0);
    const dailyLimit = Number(info?.dailyLimit || 15);
    const todayCleared = Number(info?.todayCleared || 0);
    const remain = Math.max(0, dailyLimit - todayCleared);
    const raceType = info?.raceType || currentRaceType;
    const raceLabel = HERO_RACE_NAMES[info?.heroRace || (raceType - 1)] || 'Hệ';

    ui.text('Text_settle', 'Lượt vượt tầng hôm nay:');
    ui.text('Text_settle_num', `${remain}/${dailyLimit}`);
    const sTxt = ui.el('Text_settle');
    const sNum = ui.el('Text_settle_num');
    if (sTxt) sTxt.style.left = '156px';
    if (sNum) {
        sNum.style.left = '396px';
        sNum.style.color = remain > 0 ? '#ffe383' : '#ff8e8e';
    }

    // Chấm đỏ trên nút thưởng mốc khi có mốc nhận được
    const rewBtn = ui.el('Button_rewards');
    const claimable = Number(info?.claimableStageClearCount || 0);
    if (rewBtn) {
        let dot = rewBtn.querySelector('.cl-rt-dot');
        if (claimable > 0) {
            if (!dot) {
                dot = document.createElement('div');
                dot.className = 'hvu hvu-text cl-rt-dot';
                dot.style.cssText = 'right:-2px;top:-2px;min-width:24px;height:24px;padding:0 5px;border-radius:12px;'
                    + 'justify-content:center;background:#e11d48;border:2px solid #fff;font-size:14px;font-weight:800;color:#fff;z-index:12';
                rewBtn.appendChild(dot);
            }
            dot.textContent = String(claimable);
        } else if (dot) {
            dot.remove();
        }
    }

    let banner = ui.root.querySelector('.cl-rt-power');
    if (!banner) {
        banner = document.createElement('div');
        banner.className = 'hvu hvu-text cl-rt-power';
        banner.style.cssText = 'left:48px;bottom:1212px;width:624px;height:32px;justify-content:center;border-radius:16px;'
            + 'background:rgba(14,10,28,.88);border:1px solid #d4af5a;font-size:15px;color:#ffe9a6;text-shadow:0 1px 3px #000;z-index:10';
        ui.root.appendChild(banner);
    }
    const cur = (detail?.floors || []).find((f) => f.current);
    const cleanSchedule = (info?.openDesc || '').replace(/#C\([^)]*\)/g, '').trim();
    banner.textContent = info
        ? `${info.name}: Tầng ${fmt(highest)}/${fmt(info.maxFloor)} • ${cleanSchedule || 'Mở mỗi ngày'} • Hệ ${raceLabel} & Hỗn Loạn • Đề xuất: ${fmtCompact(cur?.fightValueRecommend || 0)}`
        : 'Đang tải Tháp Hệ...';
    const titleRibbon = ui.root.querySelector('.cl-rt-title-ribbon');
    if (titleRibbon && info?.name) titleRibbon.textContent = info.name;

    const list = ui.el('ListView_tower');
    const tpl = ui.el('Panel_tower');
    const heroTpl = ui.el('Panel_hero');
    if (!list || !tpl || !detail) return;
    list.innerHTML = '';
    list.style.flexDirection = 'column';
    list.style.flexWrap = 'nowrap';
    list.style.gap = '0px';

    const bgBase = FLOOR_BG_BASE[raceType] || 1;

    [...(detail.floors || [])].sort((a, b) => b.floor - a.floor).forEach((f) => {
        const row = tpl.cloneNode(true);
        row.classList.remove('hvu-hide');
        row.style.left = '';
        row.style.bottom = '';
        const q = (n) => row.querySelector(`[data-n="${n}"]`);

        const layerTxt = q('Text_layers');
        if (layerTxt) layerTxt.textContent = f.name || `Ải ${f.floor}`;

        const locked = f.floor > highest + 1;
        const mask = q('Image_mask');
        if (mask) mask.classList.toggle('hvu-hide', !locked);

        // Nền tầng đúng theo hệ & trạng thái đã vượt (UITowerRace.lua:147, 207)
        const bg = q('Image_celebrity_bg');
        if (bg) {
            const bgId = f.cleared ? (bgBase + 1) : bgBase;
            bg.style.backgroundImage = `url('${RACE_BG_TEX}${bgId}.png')`;
        }

        const btnChal = q('Button_challenge');
        const btnRaid = q('Button_raiding');
        const btnCost = q('Button_raiding_cost');
        if (btnRaid) btnRaid.classList.add('hvu-hide');
        if (btnCost) btnCost.classList.add('hvu-hide');

        if (btnChal) {
            btnChal.classList.toggle('hvu-hide', !f.current);
            const disabled = busy || remain <= 0;
            btnChal.classList.toggle('hvu-disabled', disabled);
            const ct = btnChal.querySelector('[data-n="Text_challenge"]');
            if (ct) {
                ct.textContent = busy
                    ? 'Đang vào...'
                    : (remain > 0 ? `Khiêu chiến (${remain})` : 'Hết lượt');
            }
            btnChal.onclick = (ev) => {
                ev.stopPropagation();
                if (busy) return;
                if (remain <= 0) {
                    showToast(`Đã đạt giới hạn vượt ${dailyLimit} tầng hôm nay ở ${info?.name || 'Tháp Hệ'}.`, true);
                    return;
                }
                startBattle();
            };
        }

        const msgBtn = q('Button_message');
        if (msgBtn) {
            const mt = msgBtn.querySelector('[data-n="Text_message"]');
            if (mt) {
                mt.textContent = 'Thông tin Ải';
                mt.style.left = '-36px';
                mt.style.width = '112px';
                mt.style.fontSize = '15px';
                mt.style.justifyContent = 'center';
            }
            msgBtn.onclick = (ev) => {
                ev.stopPropagation();
                openRaceTowerMessagePopup(f);
            };
        }

        // Xem trước phần thưởng lần đầu trên góc trái tầng hiện tại
        const rewShow = q('Panel_reward_show');
        const firstIt = (f.firstReward || [])[0];
        if (rewShow) {
            if (firstIt && !f.cleared && !locked) {
                rewShow.classList.remove('hvu-hide');
                const rewSlot = rewShow.querySelector('[data-n="Panel_reward_item"]');
                const rewTitle = rewShow.querySelector('[data-n="Text_reward_name"]');
                if (rewTitle) {
                    rewTitle.textContent = 'Thưởng đầu';
                    rewTitle.style.fontSize = '15px';
                    rewTitle.style.bottom = '102px';
                }
                if (rewSlot) {
                    mountItem(rewSlot, itemCell({
                        icon: itemIconUrl(firstIt),
                        quality: firstIt.quality ?? 0,
                        count: fmtCompact(firstIt.count ?? 0),
                        size: 96,
                    }));
                    rewSlot.title = `${firstIt.name || `#${firstIt.itemId}`} ×${fmt(firstIt.count ?? 0)}`;
                }
            } else {
                rewShow.classList.add('hvu-hide');
            }
        }

        // Quái tầng (ẩn khi đã vượt tầng, khớp UITowerRace.lua:206)
        const hList = q('ListView_heros');
        if (hList && heroTpl) {
            hList.innerHTML = '';
            if (!f.cleared && !locked) {
                hList.classList.remove('hvu-hide');
                hList.style.justifyContent = 'center';
                hList.style.alignItems = 'flex-end';
                hList.style.gap = '14px';
                (f.monsters || []).forEach((m) => {
                    const hc = heroTpl.cloneNode(true);
                    hc.classList.remove('hvu-hide');
                    hc.style.position = 'relative';
                    hc.style.left = '';
                    hc.style.bottom = '';
                    hc.style.width = '104px';
                    hc.style.height = '180px';
                    const lineImg = hc.querySelector('[data-n="Image_line"]');
                    if (lineImg) lineImg.classList.add('hvu-hide');
                    const tp = hc.querySelector('[data-n="Image_type"]');
                    if (tp) {
                        const rTex = RACE_ICONS[Number(m.race || 0)];
                        tp.classList.toggle('hvu-hide', !rTex);
                        if (rTex) tp.style.backgroundImage = `url('${uiTex(rTex)}')`;
                    }
                    const lv = hc.querySelector('[data-n="Text_hero_lv"]');
                    if (lv) lv.textContent = `Lv.${m.level}`;
                    const hold = hc.querySelector('[data-n="Panel_hero_hold"]');
                    if (hold) {
                        hold.innerHTML = '';
                        hold.style.background = `url('${HEAD}${m.shapeId}.png') center/contain no-repeat`;
                        hold.title = `${m.name} (Lv.${m.level})`;
                    }
                    hList.appendChild(hc);
                });
            } else {
                hList.classList.add('hvu-hide');
            }
        }

        if (f.cleared) {
            const doneTag = document.createElement('div');
            doneTag.className = 'hvu hvu-text';
            doneTag.style.cssText = 'left:430px;bottom:108px;width:220px;height:40px;justify-content:center;border-radius:12px;'
                + 'background:rgba(20,90,45,.86);border:1px solid #6ee7b7;color:#d1fae5;font-size:20px;font-weight:800';
            doneTag.textContent = '✓ Đã chinh phục';
            row.appendChild(doneTag);
        }

        list.appendChild(row);
    });
}

async function openRaceTowerMessagePopup(f) {
    if (!f || !detail) return;
    const info = detail.info;
    const remain = Math.max(0, Number(info?.dailyLimit || 15) - Number(info?.todayCleared || 0));
    const raceLabel = HERO_RACE_NAMES[info?.heroRace || (currentRaceType - 1)] || 'Hệ';
    const ui = await openHvbvScreen('UITowerMessage', { touchClose: true });
    ui.hide('Panel_goods');
    ui.img('Image_8', '/classic-game/res/icon/UITitle/title_33.png');
    ui.click('Panel_touch', () => ui.close());

    ui.hide('Panel_line');
    const floorTag = document.createElement('div');
    floorTag.className = 'hvu hvu-text';
    floorTag.style.cssText = 'left:336px;bottom:854px;width:340px;height:36px;justify-content:flex-end;padding-right:16px;'
        + 'font:900 22px HVBV-UTM,sans-serif;color:#ffe9a6;text-shadow:0 2px 4px #000;z-index:12';
    floorTag.textContent = `${info?.name || 'Tháp Hệ'} • ${f.name || `Tầng ${f.floor}`}`;
    ui.root.appendChild(floorTag);

    ui.text('Text_rec_fight', 'Đề xuất lực chiến:');
    ui.text('Text_rec_fight_num', fmt(f.fightValueRecommend));
    ui.text('Text_fast', 'Lực chiến đội quái:');
    ui.text('Text_fast_name', fmt(f.fightValue));
    ui.text('Text_low_fight', 'Phe xuất chiến:');
    ui.text('Text_low_name', `Hệ ${raceLabel} & Hỗn Loạn`);
    ui.text('Text_des', 'Thưởng vượt tầng lần đầu');
    ui.text('Text_video', 'Video vượt ải');
    ui.text('Text_tips', `Tháp Phe không càn quét • Còn ${remain}/${info?.dailyLimit || 15} lượt thắng hôm nay`);

    ['Text_rec_fight_num', 'Text_fast_name', 'Text_low_name'].forEach((n) => {
        const el = ui.el(n);
        if (el) {
            el.style.left = '252px';
            el.style.width = '304px';
            el.style.display = 'block';
            el.style.whiteSpace = 'nowrap';
            el.style.overflow = 'hidden';
            el.style.textOverflow = 'ellipsis';
        }
    });

    const gList = ui.el('ListView_goods');
    const gTpl = ui.el('Panel_goods');
    if (gList && gTpl) {
        gList.innerHTML = '';
        gList.style.flexDirection = 'row';
        gList.style.flexWrap = 'nowrap';
        gList.style.justifyContent = 'center';
        gList.style.alignItems = 'center';
        gList.style.gap = '10px';
        gList.style.overflowX = 'auto';

        (f.firstReward || []).forEach((it) => {
            const cell = gTpl.cloneNode(true);
            cell.classList.remove('hvu-hide');
            cell.style.position = 'relative';
            cell.style.left = '';
            cell.style.bottom = '';
            cell.style.width = '100px';
            cell.style.height = '100px';
            cell.style.flex = '0 0 100px';
            const panel = cell.querySelector('[data-n="Panel_item"]');
            const badge = cell.querySelector('[data-n="Image_55"]');
            if (panel) {
                panel.style.width = '94px';
                panel.style.height = '94px';
                mountItem(panel, itemCell({
                    icon: itemIconUrl(it),
                    quality: it.quality ?? 0,
                    count: fmtCompact(it.count ?? 0),
                    size: 94,
                }));
                panel.title = `${it.name || `#${it.itemId}`} ×${fmt(it.count ?? 0)}`;
            }
            if (badge) {
                badge.classList.toggle('hvu-hide', f.cleared);
                badge.style.zIndex = '4';
            }
            gList.appendChild(cell);
        });
    }

    ui.hide('Button_raiding');
    ui.hide('Button_raiding_cost');
    const btnChal = ui.el('Button_challenge');
    ui.text('Text_challenge', remain > 0 ? 'Khiêu chiến' : 'Hết lượt');
    if (btnChal) {
        btnChal.classList.toggle('hvu-hide', !f.current);
        btnChal.classList.toggle('hvu-disabled', remain <= 0);
    }
    ui.click('Button_challenge', () => {
        if (remain <= 0) {
            showToast(`Đã đạt giới hạn vượt ${info?.dailyLimit || 15} tầng hôm nay.`, true);
            return;
        }
        ui.close();
        startBattle();
    });
    ui.click('Button_video', () => { ui.close(); openVideo('TOWER'); });
}

async function loadDetail() {
    try {
        detail = await GameApi.getOriginalRaceTowerDetail(currentRaceType);
        renderRaceTower();
    } catch (e) {
        showToast(e.message || 'Không tải được dữ liệu Tháp Hệ', true);
    }
}

async function startBattle() {
    if (busy || !activeUi) return;
    busy = true;
    const runId = ++raceRun;
    renderRaceTower();
    try {
        const res = await GameApi.challengeOriginalRaceTower(currentRaceType);
        const report = { ...res.battle, originalAward: res.award };
        const towerName = detail?.info?.name || 'Tháp Hệ';
        await playBattle(report, {
            host: document.getElementById('classicRoot'),
            ground: 2010 + (Number(currentRaceType) || 1),
            title: report.stageTitle || towerName,
            playerName: state.data?.profile?.username || 'Bạn',
            onClose: async () => {
                await refreshState();
                await loadDetail();
                showToast(
                    res.victory
                        ? `Đã chinh phục tầng ${res.floor} ${towerName}!`
                        : `Chưa vượt qua tầng này ở ${towerName}. Hãy nâng cấp tướng đúng hệ rồi thử lại!`,
                );
            },
            onReplay: async () => {
                await refreshState();
                if (runId !== raceRun) return;
                busy = false;
                await startBattle();
            },
        });
    } catch (e) {
        showToast(e.message || 'Không thể khiêu chiến Tháp Hệ', true);
    } finally {
        if (runId === raceRun) {
            busy = false;
            renderRaceTower();
        }
    }
}

export async function openRaceTower(raceType, opts = {}) {
    closeRaceTower();
    currentRaceType = Number(raceType || 2);
    onCloseCb = typeof opts.onClose === 'function' ? opts.onClose : null;
    const ui = await openHvbvScreen('UITowerRace', { touchClose: false });
    activeUi = ui;

    ['Button_add', 'Button_fund', 'Panel_tower', 'Panel_hero'].forEach((n) => ui.hide(n));

    // Tiêu đề tháp theo hệ — luôn hiển thị đúng tên Việt Hóa của Tháp Hệ đang mở (tránh lệch ảnh gốc)
    const bannerIdx = Math.max(1, Math.min(5, currentRaceType - 1));
    ui.img('Image_2', uiTex(`ui_towerrace_${bannerIdx}.png`));
    const img2 = ui.el('Image_2');
    if (img2) {
        img2.style.height = '58px';
        img2.style.bottom = '1148px';
        const ribbon = document.createElement('div');
        ribbon.className = 'hvu hvu-text cl-rt-title-ribbon';
        ribbon.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;align-items:center;'
            + 'background:linear-gradient(180deg,#ffcf40,#d97706);border:2px solid #fff3c4;border-radius:14px;'
            + 'font:900 24px HVBV-UTM,sans-serif;color:#4a1d04;text-shadow:0 1px 0 rgba(255,255,255,.7);z-index:3';
        ribbon.textContent = `Tháp ${HERO_RACE_NAMES[currentRaceType - 1] || 'Hệ'}`;
        img2.innerHTML = '';
        img2.appendChild(ribbon);
    }
    const instrBtn = ui.el('Button_instr');
    if (instrBtn) {
        instrBtn.style.left = '522px';
        instrBtn.style.bottom = '1148px';
        instrBtn.style.zIndex = '12';
    }
    const instrTxt = ui.el('Text_instr');
    if (instrTxt) { instrTxt.style.left = '-42px'; instrTxt.style.width = '112px'; instrTxt.style.fontSize = '15px'; }

    const rewBtn = ui.el('Button_rewards');
    if (rewBtn) {
        [...rewBtn.childNodes].forEach((n) => { if (n.nodeType === 3) n.nodeValue = ''; });
        const rt = rewBtn.querySelector('[data-n="Text_rewards"]');
        if (rt) rt.textContent = ROAD_TITLES[currentRaceType] || 'Thưởng mốc';
    }
    const rankBtn = ui.el('Button_rank');
    if (rankBtn) {
        const rkt = rankBtn.querySelector('[data-n="Text_rank"]');
        if (rkt) rkt.textContent = 'BXH';
    }

    ui.all('Button_back').forEach((b) => ui.click(b, () => closeRaceTower()));
    ui.click('Button_rank', () => openRankDetail(`RACE_TOWER_${currentRaceType}`, detail?.info?.name ? `BXH ${detail.info.name}` : 'BXH Tháp Hệ'));
    ui.click('Button_rewards', () => {
        openStageClearBox({
            progressPrefix: 'Tầng',
            loadData: async () => {
                await loadDetail();
                return { progress: detail?.info?.floor || 0, items: detail?.stageClear || [] };
            },
            claimNext: () => GameApi.claimOriginalRaceTowerStageClear(currentRaceType),
            onGoto: () => startBattle(),
        });
    });
    ui.click('Button_instr', () => openRuleModal({
        title: `Luật ${detail?.info?.name || 'Tháp Phe'}`,
        sections: RACE_TOWER_RULE_SECTIONS,
    }));

    detail = null;
    renderRaceTower();
    await loadDetail();
    return ui;
}

export function closeRaceTower() {
    if (activeUi) {
        activeUi.close();
        activeUi = null;
        const cb = onCloseCb;
        onCloseCb = null;
        if (cb) cb();
    }
}
