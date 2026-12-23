// Classic — G7: Hệ thống Video phát lại trận đấu gốc (UIVideo / UIVideoRecords / UIVideoCollect / UIVideoShareTips / TAB_ReVideo).
// 100% dựng bằng clone node CSB gốc (Panel_video, Panel_hero, Button_myfriend_1, UIVideoShareTips).
import { openHvbvScreen, originalStarBadge, uiTex } from '../engine/csb-ui.js';
import { GameApi } from '../core/api.js';
import { openRewardModal } from '../core/confirm.js';
import { fmtCompact, refreshState, showToast, state, withActionLock } from '../core/state.js';
import { openBattleStatsModalFromReport, playBattle } from './battle.js';

let activeVideoUi = null;

const RACE_IMGS = {
    1: 'common_33.png',
    2: 'common_34.png',
    3: 'common_35.png',
    4: 'common_36.png',
    5: 'common_37.png',
    6: 'common_382.png',
};

const TABS = [
    { key: 'ALL', label: 'Đề xuất' },
    { key: 'SPAR', label: 'So tài' },
    { key: 'ARENA', label: 'Đấu trường' },
    { key: 'CAMPAIGN', label: 'Chinh chiến' },
    { key: 'TOWER', label: 'Tháp' },
    { key: 'BOSS', label: 'Boss & Bang' },
];

function heroHeadUrl(modelId) {
    const id = String(modelId || '0').replace(/[^0-9]/g, '') || '0';
    return `/classic-game/res/icon/HeroHead/herohead_${id}.png`;
}

function formatTime(ms) {
    const d = new Date(Number(ms || Date.now()));
    const p = (n) => String(n).padStart(2, '0');
    return `${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}`;
}

function qualityForStars(stars) {
    const s = Number(stars || 5);
    if (s >= 10) return 5;
    if (s >= 6) return 4;
    if (s >= 5) return 3;
    return 2;
}

/**
 * Clone Panel_hero chuẩn CSB gốc (UIVideo.lua:453-499) để gắn vào Panel_hero_line_1..18 (scale 0.47).
 */
function buildCsbHeroSlot(heroTpl, unit) {
    const node = heroTpl.cloneNode(true);
    node.classList.remove('hvu-hide');
    node.style.position = 'absolute';
    node.style.left = '0px';
    node.style.bottom = '0px';
    node.style.width = '110px';
    node.style.height = '110px';
    node.style.pointerEvents = 'auto';
    node.title = `${unit.name || 'Anh Hùng'} • Lv.${unit.level || 1} • ${unit.stars || 5}★`;

    const q = (n) => node.querySelector(`[data-n="${n}"]`);
    const bg = q('Image_bg');
    if (bg) bg.style.backgroundImage = `url('${uiTex(`quality_bg_${qualityForStars(unit.stars)}.png`)}')`;

    const icon = q('Image_icon');
    if (icon) {
        icon.style.backgroundImage = `url('${heroHeadUrl(unit.modelId)}')`;
        icon.style.backgroundSize = 'cover';
        icon.style.backgroundPosition = 'center';
    }

    const raceImg = q('Image_race_type');
    if (raceImg) {
        const rt = RACE_IMGS[Number(unit.race) || 1] || 'common_33.png';
        raceImg.style.backgroundImage = `url('${uiTex(rt)}')`;
    }

    const help = q('Image_help');
    if (help) help.classList.add('hvu-hide');

    const lv = q('Text_lv');
    if (lv) {
        lv.textContent = String(unit.level || 1);
        lv.style.color = '#ffffff';
        lv.style.textShadow = '0 2px 3px #000';
    }

    const stars = Math.max(1, Number(unit.stars || 5));
    // UIVideo.json dùng Image_star (dựng bằng originalStarBadge dùng star_1..3.png có sẵn 100% trong ui/tex),
    // còn UIVideoRecords/Collect dùng Panel_star + Panel_star_high
    const singleStar = node.querySelector(':scope > [data-n="Image_star"]');
    const panelStar = q('Panel_star');
    const panelStarHigh = q('Panel_star_high');
    if (singleStar) {
        singleStar.style.backgroundImage = 'none';
        singleStar.innerHTML = '';
        const badge = originalStarBadge(stars, { width: 92, height: 22 });
        badge.style.left = '-11px';
        badge.style.bottom = '2px';
        singleStar.appendChild(badge);
    } else if (panelStar && panelStarHigh) {
        if (stars <= 5) {
            panelStar.classList.remove('hvu-hide');
            panelStarHigh.classList.add('hvu-hide');
            for (let i = 1; i <= 5; i++) {
                const st = panelStar.querySelector(`[data-n="Image_star_${i}"]`);
                if (st) {
                    st.classList.toggle('hvu-hide', i > stars);
                    st.style.backgroundImage = `url('${uiTex('star_1.png')}')`;
                }
            }
        } else {
            panelStar.classList.add('hvu-hide');
            panelStarHigh.classList.remove('hvu-hide');
            const highImg = panelStarHigh.querySelector('[data-n="Image_star"]');
            if (highImg) highImg.style.backgroundImage = `url('${uiTex(stars >= 10 ? 'star_3.png' : 'star_2.png')}')`;
            const highLv = panelStarHigh.querySelector('[data-n="Text_star_lv"]');
            if (highLv) highLv.textContent = String(stars);
        }
    }
    return node;
}

function placeTeamIntoSlots(panelEl, heroTpl, units, baseSlot) {
    for (let i = 0; i < 9; i++) {
        const slotEl = panelEl.querySelector(`[data-n="Panel_hero_line_${baseSlot + i}"]`);
        if (slotEl) slotEl.innerHTML = '';
    }
    const used = new Set();
    const list = Array.isArray(units) ? units : [];
    for (const u of list) {
        let localSlot = Number(u.slot || 0);
        if (localSlot < 1 || localSlot > 9 || used.has(localSlot)) {
            for (let k = 1; k <= 9; k++) {
                if (!used.has(k)) { localSlot = k; break; }
            }
        }
        if (localSlot < 1 || localSlot > 9) continue;
        used.add(localSlot);
        const host = panelEl.querySelector(`[data-n="Panel_hero_line_${baseSlot + localSlot - 1}"]`);
        if (host) {
            host.innerHTML = '';
            host.appendChild(buildCsbHeroSlot(heroTpl, u));
        }
    }
}

/**
 * Phát lại 1 trận từ videoId (dùng chung cho UIVideo, UIArenaVideo, UIChat).
 */
export async function playVideoReplayById(videoId, { onAfterWatch = null } = {}) {
    await withActionLock(async () => {
        try {
            const res = await GameApi.watchOriginalVideoReplay(videoId);
            if (!res?.report) {
                showToast('Không có dữ liệu phát lại cho trận này.', true);
                return;
            }
            const v = res.video || {};
            if (typeof onAfterWatch === 'function') onAfterWatch(v);
            await playBattle(res.report, {
                host: document.getElementById('classicRoot'),
                ground: { SPAR: 100, ARENA: 5000, CAMPAIGN: 1001, TOWER: 2000, BOSS: 6002 }[v.category],
                title: v.modeTitle || 'Phát lại trận đấu',
                playerName: v.ownerName || 'Phe Ta',
                enemyName: v.enemyName || 'Phe Địch',
                isReplay: true,
                nextLabel: 'Xem lại',
            });
        } catch (e) {
            showToast(e.message || 'Không tải được dữ liệu phát lại.', true);
        }
    });
}

/**
 * Mở thẳng bảng Số liệu chiến đấu (UIFightData.csb) cho 1 videoId.
 */
export async function openVideoStatsById(videoId) {
    await withActionLock(async () => {
        try {
            const res = await GameApi.watchOriginalVideoReplay(videoId);
            if (!res?.report) {
                showToast('Không có dữ liệu số liệu trận này.', true);
                return;
            }
            const v = res.video || {};
            await openBattleStatsModalFromReport(res.report, {
                playerName: v.ownerName || 'Phe Ta',
                enemyName: v.enemyName || 'Phe Địch',
                onReplay: () => playVideoReplayById(videoId),
            });
        } catch (e) {
            showToast(e.message || 'Không tải được số liệu trận đấu.', true);
        }
    });
}

/**
 * Popup chọn kênh chia sẻ chuẩn UIVideoShareTips.csb (UIVideoShareTips.lua: ẩn Guild khi chưa có Bang Hội).
 */
export async function openVideoShareTips(video, onShared, { hasGuild = true } = {}) {
    const ui = await openHvbvScreen('UIVideoShareTips', { touchClose: true, zIndex: 1450 });
    ui.hide('Button_service');
    ui.text('Text_world', 'Kênh Thế Giới');
    ui.text('Text_guild', 'Kênh Bang Hội');

    const imgShare = ui.el('Image_share');
    const bw = ui.el('Button_world');
    const bg = ui.el('Button_guild');
    if (hasGuild) {
        if (imgShare) {
            imgShare.style.width = '240px';
            imgShare.style.height = '154px';
            imgShare.style.left = '240px';
            imgShare.style.bottom = '560px';
        }
        if (bw) { bw.style.left = '20px'; bw.style.bottom = '84px'; bw.style.width = '200px'; }
        if (bg) { ui.show(bg, true); bg.style.left = '20px'; bg.style.bottom = '20px'; bg.style.width = '200px'; }
    } else {
        if (imgShare) {
            imgShare.style.width = '240px';
            imgShare.style.height = '96px';
            imgShare.style.left = '240px';
            imgShare.style.bottom = '590px';
        }
        if (bw) { bw.style.left = '20px'; bw.style.bottom = '22px'; bw.style.width = '200px'; }
        if (bg) ui.hide(bg);
    }

    const doShare = async (channel) => {
        await withActionLock(async () => {
            try {
                const res = await GameApi.shareOriginalVideo(video.id, channel);
                showToast(res?.message || 'Đã chia sẻ bản phát lại!');
                ui.close();
                if (typeof onShared === 'function') onShared(res);
            } catch (e) {
                showToast(e.message || 'Không thể chia sẻ video lúc này.', true);
            }
        });
    };
    ui.click('Button_world', () => doShare('WORLD'));
    if (hasGuild) ui.click('Button_guild', () => doShare('GUILD'));
    return ui;
}

function styleBtnLabel(btn, textName, label, color = '#fff6d8') {
    if (!btn) return;
    const tx = btn.querySelector(`[data-n="${textName}"]`);
    if (tx) {
        tx.textContent = label;
        tx.style.width = '88px';
        tx.style.left = '-14px';
        tx.style.bottom = '-22px';
        tx.style.justifyContent = 'center';
        tx.style.fontSize = '15px';
        tx.style.color = color;
        tx.style.textShadow = '0 1px 2px #000';
        tx.style.whiteSpace = 'nowrap';
    }
}

/**
 * Dựng 1 thẻ trận đấu bằng 100% clone CSB Panel_video (UIVideo / UIVideoRecords / UIVideoCollect).
 */
function populateVideoCard(cardTpl, heroTpl, v, { onRefresh, canPraiseReward = false, hasGuild = true }) {
    const card = cardTpl.cloneNode(true);
    card.classList.remove('hvu-hide');
    card.style.position = 'relative';
    card.style.left = '0px';
    card.style.bottom = '0px';
    card.style.width = '660px';
    card.style.height = '370px';
    card.style.flex = '0 0 auto';

    const q = (n) => card.querySelector(`[data-n="${n}"]`);
    ['Text_change_des', 'Text_def_des', 'Panel_my_help', 'Panel_other_help'].forEach(n => {
        const el = q(n);
        if (el) el.classList.add('hvu-hide');
    });

    // Phe trái (Panel_line_show)
    const leftPanel = q('Panel_line_show');
    if (leftPanel) {
        const nm = leftPanel.querySelector('[data-n="Text_player_name"]');
        if (nm) {
            nm.textContent = v.ownerName || 'Học viên';
            nm.style.display = 'block';
            nm.style.left = '12px';
            nm.style.width = '148px';
            nm.style.maxWidth = '148px';
            nm.style.whiteSpace = 'nowrap';
            nm.style.overflow = 'hidden';
            nm.style.textOverflow = 'ellipsis';
            nm.style.fontSize = '19px';
            nm.style.color = '#4a2204';
            nm.style.textShadow = 'none';
        }
        const lv = leftPanel.querySelector('[data-n="Text_player_lv"]');
        if (lv) {
            lv.textContent = `Lv.${v.ownerLevel || 1}`;
            lv.style.left = '164px';
            lv.style.width = '64px';
            lv.style.fontSize = '17px';
            lv.style.color = '#8a3e07';
            lv.style.textShadow = 'none';
        }
        const resImg = leftPanel.querySelector('[data-n="Image_result"]');
        if (resImg) resImg.classList.toggle('hvu-hide', !v.victory);
        const pwr = leftPanel.querySelector('[data-n="Text_power_num"]');
        if (pwr) {
            pwr.textContent = fmtCompact(v.ownerPower || 0);
            pwr.style.width = '120px';
            pwr.style.fontSize = '19px';
            pwr.style.color = '#5d2b05';
            pwr.style.textShadow = 'none';
        }
        const up = leftPanel.querySelector('[data-n="Image_up"]');
        if (up) up.classList.add('hvu-hide');
        const gp = leftPanel.querySelector('[data-n="Text_guild_pvp_1"]');
        if (gp) gp.classList.add('hvu-hide');
        placeTeamIntoSlots(leftPanel, heroTpl, v.atkTeam, 1);
    }

    // Phe phải (Panel_other_show)
    const rightPanel = q('Panel_other_show');
    if (rightPanel) {
        const nm = rightPanel.querySelector('[data-n="Text_player_name"]');
        if (nm) {
            nm.textContent = v.enemyName || 'Đối thủ';
            nm.style.display = 'block';
            nm.style.left = '0px';
            nm.style.width = '142px';
            nm.style.maxWidth = '142px';
            nm.style.textAlign = 'right';
            nm.style.whiteSpace = 'nowrap';
            nm.style.overflow = 'hidden';
            nm.style.textOverflow = 'ellipsis';
            nm.style.fontSize = '19px';
            nm.style.color = '#4a2204';
            nm.style.textShadow = 'none';
        }
        const lv = rightPanel.querySelector('[data-n="Text_player_lv"]');
        if (lv) {
            lv.textContent = `Lv.${v.enemyLevel || 1}`;
            lv.style.left = '150px';
            lv.style.width = '68px';
            lv.style.justifyContent = 'flex-start';
            lv.style.fontSize = '17px';
            lv.style.color = '#8a3e07';
            lv.style.textShadow = 'none';
        }
        const resImg = rightPanel.querySelector('[data-n="Image_result"]');
        if (resImg) resImg.classList.toggle('hvu-hide', !!v.victory);
        const pwrImg = rightPanel.querySelector('[data-n="Image_power"]');
        if (pwrImg) pwrImg.style.left = '66px';
        const pwr = rightPanel.querySelector('[data-n="Text_power_num"]');
        if (pwr) {
            pwr.textContent = fmtCompact(v.enemyPower || 0);
            pwr.style.left = '130px';
            pwr.style.width = '88px';
            pwr.style.justifyContent = 'flex-start';
            pwr.style.fontSize = '19px';
            pwr.style.color = '#5d2b05';
            pwr.style.textShadow = 'none';
        }
        const up = rightPanel.querySelector('[data-n="Image_up"]');
        if (up) up.classList.add('hvu-hide');
        const gp = rightPanel.querySelector('[data-n="Text_guild_pvp_2"]');
        if (gp) gp.classList.add('hvu-hide');
        placeTeamIntoSlots(rightPanel, heroTpl, v.defTeam, 10);
    }

    // Khu vực giữa: Số hiệp, nút Xem lại (Button_round), tên chế độ, thời gian
    const roundNum = q('Text_round_num');
    if (roundNum) {
        roundNum.textContent = `${v.totalRounds || 1}/15 hiệp`;
        roundNum.style.left = '252px';
        roundNum.style.width = '156px';
        roundNum.style.justifyContent = 'center';
        roundNum.style.fontSize = '17px';
        roundNum.style.color = '#5d2b05';
        roundNum.style.textShadow = 'none';
    }
    const sysName = q('Text_sys_name');
    if (sysName) {
        sysName.textContent = v.categoryLabel || 'Chinh Chiến';
        sysName.style.left = '246px';
        sysName.style.width = '168px';
        sysName.style.justifyContent = 'center';
        sysName.style.fontSize = '16px';
        sysName.style.fontWeight = '900';
        sysName.style.color = v.category === 'SPAR' ? '#b45309' : '#6c3408';
        sysName.style.textShadow = 'none';
    }
    const fightTime = q('Text_fight_time');
    if (fightTime) {
        fightTime.textContent = formatTime(v.createdAtEpochMs);
        fightTime.style.left = '246px';
        fightTime.style.width = '168px';
        fightTime.style.justifyContent = 'center';
        fightTime.style.fontSize = '14px';
        fightTime.style.color = '#7b5431';
        fightTime.style.textShadow = 'none';
    }

    const playNumEl = q('Text_playit_num');
    const shareNumEl = q('Text_share_num');
    const clickNumEl = q('Text_click_num');
    const styleCount = (el, val) => {
        if (!el) return;
        el.textContent = String(val || 0);
        el.style.width = '54px';
        el.style.justifyContent = 'flex-start';
        el.style.fontSize = '16px';
        el.style.color = '#5d2b05';
        el.style.textShadow = 'none';
    };
    styleCount(playNumEl, v.viewsCount);
    styleCount(shareNumEl, v.sharesCount);
    styleCount(clickNumEl, v.likesCount);

    // Nút Xem lại (Button_round — giữa thẻ; ẩn Text_round để không đè lên Text_sys_name bên dưới)
    const btnWatch = q('Button_round');
    if (btnWatch) {
        btnWatch.style.pointerEvents = 'auto';
        btnWatch.style.cursor = 'pointer';
        btnWatch.title = `Xem lại: ${v.modeTitle || ''}`;
        const rt = btnWatch.querySelector('[data-n="Text_round"]');
        if (rt) rt.classList.add('hvu-hide');
        btnWatch.onclick = (ev) => {
            ev.stopPropagation();
            playVideoReplayById(v.id, {
                onAfterWatch: (updated) => {
                    if (playNumEl) playNumEl.textContent = String(updated.viewsCount ?? ((v.viewsCount || 0) + 1));
                },
            });
        };
    }

    // Hàng 4 nút chức năng CSB phía dưới: nằm gọn giữa 2 nhãn Lực Chiến (192..446px) — 0px chồng lấn
    const placeActionBtn = (btn, leftPx) => {
        if (!btn) return;
        btn.classList.remove('hvu-hide');
        btn.style.left = `${leftPx}px`;
        btn.style.bottom = '58px';
        btn.style.width = '52px';
        btn.style.height = '52px';
        btn.style.pointerEvents = 'auto';
    };

    const btnData = q('Button_data');
    if (btnData) {
        placeActionBtn(btnData, 194);
        btnData.style.cursor = 'pointer';
        btnData.title = 'Xem số liệu sát thương & trị liệu';
        styleBtnLabel(btnData, 'Text_data', 'Số liệu', '#4a2204');
        const dt = btnData.querySelector('[data-n="Text_data"]');
        if (dt) { dt.style.textShadow = 'none'; dt.style.left = '-18px'; }
        btnData.onclick = (ev) => {
            ev.stopPropagation();
            openVideoStatsById(v.id);
        };
    }

    const btnShare = q('Button_share');
    if (btnShare) {
        placeActionBtn(btnShare, 266);
        btnShare.style.cursor = 'pointer';
        btnShare.title = 'Chia sẻ lên Kênh Chat';
        styleBtnLabel(btnShare, 'Text_share', 'Chia sẻ', '#4a2204');
        const st = btnShare.querySelector('[data-n="Text_share"]');
        if (st) { st.style.textShadow = 'none'; st.style.left = '-18px'; }
        btnShare.onclick = (ev) => {
            ev.stopPropagation();
            openVideoShareTips(v, (res) => {
                if (shareNumEl) shareNumEl.textContent = String(res?.video?.sharesCount ?? ((v.sharesCount || 0) + 1));
                if (typeof onRefresh === 'function') onRefresh();
            }, { hasGuild });
        };
    }

    const btnCollect = q('Button_collect');
    if (btnCollect) {
        placeActionBtn(btnCollect, 338);
        btnCollect.style.cursor = 'pointer';
        btnCollect.style.filter = v.collectedByMe ? 'brightness(1.18) drop-shadow(0 0 6px #f59e0b)' : '';
        styleBtnLabel(btnCollect, 'Text_collect', v.collectedByMe ? 'Đã lưu' : 'Lưu', v.collectedByMe ? '#b45309' : '#4a2204');
        const ct = btnCollect.querySelector('[data-n="Text_collect"]');
        if (ct) { ct.style.textShadow = 'none'; ct.style.left = '-18px'; }
        btnCollect.onclick = (ev) => {
            ev.stopPropagation();
            withActionLock(async () => {
                try {
                    const res = await GameApi.toggleCollectOriginalVideo(v.id);
                    showToast(res?.message || 'Đã cập nhật Bộ sưu tập!');
                    if (typeof onRefresh === 'function') await onRefresh();
                } catch (e) {
                    showToast(e.message || 'Không thể lưu video.', true);
                }
            });
        };
    }

    const btnLike = q('Button_click');
    if (btnLike) {
        placeActionBtn(btnLike, 410);
        btnLike.style.cursor = v.praisedByMe ? 'default' : 'pointer';
        btnLike.style.filter = v.praisedByMe ? 'grayscale(1) brightness(.85)' : '';
        styleBtnLabel(btnLike, 'Text_click', v.praisedByMe ? 'Đã thích' : 'Thích', v.praisedByMe ? '#7b5431' : '#4a2204');
        const lt = btnLike.querySelector('[data-n="Text_click"]');
        if (lt) { lt.style.textShadow = 'none'; lt.style.left = '-18px'; }
        if (!v.praisedByMe && canPraiseReward) {
            const dot = document.createElement('div');
            dot.style.cssText = 'position:absolute;right:2px;top:2px;width:14px;height:14px;border-radius:50%;background:#ef4444;border:2px solid #fff;pointer-events:none';
            btnLike.appendChild(dot);
        }
        btnLike.onclick = (ev) => {
            ev.stopPropagation();
            if (v.praisedByMe) {
                showToast('Bạn đã thích video này rồi.');
                return;
            }
            withActionLock(async () => {
                try {
                    const res = await GameApi.likeOriginalVideo(v.id);
                    showToast(res?.message || 'Đã thích trận đấu!');
                    if (res?.goldRewarded > 0) {
                        await refreshState({ force: true });
                        openRewardModal({
                            title: 'THƯỞNG THÍCH VIDEO',
                            subtitle: `Lượt thích hôm nay: ${res.dailyPraiseUsed}/${res.dailyPraiseLimit}`,
                            items: [{
                                icon: '/classic-game/res/icon/Item/item_8001.png',
                                name: 'Vàng',
                                count: res.goldRewarded,
                                quality: 3,
                            }],
                        }).catch(() => {});
                    }
                    window.dispatchEvent(new Event('hvbv:refresh-video-dot'));
                    if (typeof onRefresh === 'function') await onRefresh();
                } catch (e) {
                    showToast(e.message || 'Không thể thích video.', true);
                }
            });
        };
    }

    return card;
}

/** Popup Lịch sử trận của tôi (UIVideoRecords) hoặc Bộ sưu tập (UIVideoCollect) */
async function openVideoSubModal(mode, onChanged) {
    const isCollect = mode === 'collect';
    const ui = await openHvbvScreen(isCollect ? 'UIVideoCollect' : 'UIVideoRecords', { touchClose: true });
    ui.hide('Panel_video');
    ui.hide('Panel_hero');

    const titleEl = ui.el('Image_title');
    if (titleEl) {
        const lbl = document.createElement('div');
        lbl.className = 'hvu hvu-text';
        lbl.style.cssText = 'inset:0;width:100%;height:100%;justify-content:center;align-items:center;font-size:24px;color:#fff6d0;text-shadow:0 2px 4px #000';
        lbl.textContent = isCollect ? 'BỘ SƯU TẬP' : 'GHI CHÉP CÁ NHÂN';
        titleEl.style.backgroundImage = 'none';
        titleEl.appendChild(lbl);
    }

    const list = ui.el('ListView_mu_video');
    const cardTpl = ui.el('Panel_video');
    const heroTpl = ui.el('Panel_hero');
    if (list) {
        list.style.display = 'flex';
        list.style.flexDirection = 'column';
        list.style.flexWrap = 'nowrap';
        list.style.alignItems = 'center';
        list.style.gap = '10px';
        list.style.overflowX = 'hidden';
        list.style.overflowY = 'auto';
        list.style.padding = '6px 0';
        list.style.left = '30px';
    }

    async function load() {
        try {
            const feed = isCollect
                ? await GameApi.getOriginalCollectedVideos()
                : await GameApi.getOriginalPersonalVideos();
            const items = feed?.videos || [];
            if (isCollect) {
                const cnt = ui.text('Text_collect_num', `Đã lưu: ${feed?.collectedCount || items.length}/${feed?.maxCollectRecords || 20}`);
                if (cnt) { cnt.style.left = '410px'; cnt.style.width = '240px'; cnt.style.justifyContent = 'flex-end'; cnt.style.color = '#5a2804'; cnt.style.textShadow = 'none'; }
            } else {
                const des = ui.text('Text_des', `Ghi chép: ${items.length}/${feed?.maxPersonalRecords || 20}`);
                if (des) { des.style.left = '410px'; des.style.width = '240px'; des.style.justifyContent = 'flex-end'; des.style.color = '#5a2804'; des.style.textShadow = 'none'; }
            }
            ui.show('Image_no_list', items.length === 0);
            ui.text('Text_no_list_des', isCollect ? 'Chưa có trận nào được lưu vào Bộ sưu tập' : 'Chưa có lịch sử chiến đấu cá nhân');
            if (list && cardTpl && heroTpl) {
                list.innerHTML = '';
                const canPraiseReward = (feed?.dailyPraiseUsed || 0) < (feed?.dailyPraiseLimit || 3);
                const hasGuild = Boolean(feed?.hasGuild);
                items.forEach(v => {
                    list.appendChild(populateVideoCard(cardTpl, heroTpl, v, {
                        canPraiseReward,
                        hasGuild,
                        onRefresh: async () => {
                            await load();
                            if (typeof onChanged === 'function') await onChanged();
                        },
                    }));
                });
            }
        } catch (e) {
            showToast(e.message || 'Không tải được danh sách video.', true);
        }
    }

    await load();
    return ui;
}

/** Màn Video phát lại trận đấu chính (UIVideo.csb) */
export async function openVideo(initialTab = 'ALL') {
    closeVideo();
    const ui = await openHvbvScreen('UIVideo', { touchClose: false });
    activeVideoUi = ui;

    const act = ui.el('Panel_aciton');
    if (act) {
        act.style.left = '0px';
        act.style.bottom = '0px';
    }
    ['Panel_video', 'Panel_hero', 'Panel_region', 'Panel_region_show', 'Panel_region_select', 'Button_myfriend_1']
        .forEach(n => ui.hide(n));

    let curTab = TABS.some(t => t.key === initialTab) ? initialTab : 'ALL';
    let onlyVictory = false;
    let onlyNearLevel = false;
    let lastFeed = null;

    // Checkbox lọc "Chỉ trận thắng" — căn hàng lọc ngang y ≈ 964..1012 không đè tab trên & Panel_region bên phải
    const chk = ui.el('CheckBox_lv');
    const chkTxt = ui.el('Text_lv');
    if (chk) {
        chk.style.left = '306px';
        chk.style.bottom = '970px';
        chk.style.width = '36px';
        chk.style.height = '36px';
    }
    if (chkTxt) {
        chkTxt.textContent = 'Chỉ trận thắng';
        chkTxt.style.left = '42px';
        chkTxt.style.bottom = '6px';
        chkTxt.style.width = '150px';
        chkTxt.style.justifyContent = 'flex-start';
        chkTxt.style.fontSize = '16px';
        chkTxt.style.color = '#4a2204';
        chkTxt.style.textShadow = 'none';
    }
    const syncCheckVisual = () => {
        if (!chk) return;
        chk.style.backgroundImage = `url('${uiTex(onlyVictory ? 'common_44.png' : 'common_43.png')}')`;
    };
    syncCheckVisual();
    if (chk) {
        chk.style.pointerEvents = 'auto';
        chk.style.cursor = 'pointer';
        chk.onclick = () => {
            onlyVictory = !onlyVictory;
            syncCheckVisual();
            renderFeedList();
        };
    }

    // Nút lọc nhanh "Cùng cấp ±30" (TAB_ReVideo.Reportlevel = 30) giữ đúng hàng gốc Panel_region (x=467, y=963)
    const regionPanel = ui.el('Panel_region');
    if (regionPanel) {
        ui.show(regionPanel, true);
        regionPanel.style.left = '467px';
        regionPanel.style.bottom = '963px';
        regionPanel.style.width = '244px';
        regionPanel.style.height = '50px';
        regionPanel.style.cursor = 'pointer';
        regionPanel.style.pointerEvents = 'auto';
        const regBg = regionPanel.querySelector('[data-n="Image_52_0"]');
        if (regBg) {
            regBg.style.left = '52px';
            regBg.style.bottom = '6px';
            regBg.style.width = '168px';
            regBg.style.height = '38px';
        }
        const regArrow = regionPanel.querySelector('[data-n="Button_pull_down_2"]');
        if (regArrow) {
            regArrow.style.left = '184px';
            regArrow.style.bottom = '7px';
            regArrow.style.width = '36px';
            regArrow.style.height = '36px';
            regArrow.style.pointerEvents = 'none';
        }
        const regTxt = regionPanel.querySelector('[data-n="Text_region_show"]');
        const syncNearBtn = () => {
            const diff = lastFeed?.reportLevelRange || 30;
            if (regTxt) {
                regTxt.textContent = onlyNearLevel ? `Cùng cấp ±${diff}` : 'Mọi cấp độ';
                regTxt.style.left = '58px';
                regTxt.style.bottom = '13px';
                regTxt.style.width = '126px';
                regTxt.style.height = '24px';
                regTxt.style.justifyContent = 'center';
                regTxt.style.fontSize = '15px';
                regTxt.style.color = onlyNearLevel ? '#ffe066' : '#fff3c4';
                regTxt.style.textShadow = '0 1px 2px #000';
            }
            regionPanel.style.filter = onlyNearLevel ? 'brightness(1.14) drop-shadow(0 0 4px #f59e0b)' : '';
        };
        syncNearBtn();
        regionPanel.onclick = () => {
            onlyNearLevel = !onlyNearLevel;
            syncNearBtn();
            loadFeed();
        };
        regionPanel._syncNearBtn = syncNearBtn;
    }

    // Dựng thanh tab 1 hàng vừa khít 6 mục bằng 100% clone Button_myfriend_1 chuẩn UIVideo.lua:34-42
    const tabList = ui.el('ListView_btn');
    const tabTpl = ui.el('Button_myfriend_1');
    const tabNodes = new Map();
    if (tabList && tabTpl) {
        tabList.innerHTML = '';
        tabList.style.display = 'flex';
        tabList.style.flexDirection = 'row';
        tabList.style.flexWrap = 'nowrap';
        tabList.style.alignItems = 'center';
        tabList.style.justifyContent = 'space-between';
        tabList.style.gap = '4px';
        tabList.style.overflowX = 'hidden';
        tabList.style.overflowY = 'hidden';
        tabList.style.left = '32px';
        tabList.style.width = '652px';

        TABS.forEach(t => {
            const btn = tabTpl.cloneNode(true);
            btn.classList.remove('hvu-hide');
            btn.style.position = 'relative';
            btn.style.left = '0px';
            btn.style.bottom = '0px';
            btn.style.width = '105px';
            btn.style.height = '56px';
            btn.style.flex = '1 1 0';
            btn.style.pointerEvents = 'auto';
            btn.style.cursor = 'pointer';
            const tx = btn.querySelector('[data-n="Text_btn"]');
            if (tx) {
                tx.textContent = t.label;
                tx.style.left = '0px';
                tx.style.width = '100%';
                tx.style.justifyContent = 'center';
                tx.style.fontSize = '15px';
                tx.style.whiteSpace = 'nowrap';
            }
            btn.onclick = () => {
                if (curTab === t.key) return;
                curTab = t.key;
                syncTabs();
                loadFeed();
            };
            tabNodes.set(t.key, btn);
            tabList.appendChild(btn);
        });
    }

    function syncTabs() {
        tabNodes.forEach((btn, key) => {
            const active = key === curTab;
            btn.style.filter = active ? 'brightness(1.32) saturate(1.25) drop-shadow(0 0 6px #ffd36b)' : 'brightness(.82)';
            btn.style.outline = active ? '2px solid #ffd84d' : 'none';
            const tx = btn.querySelector('[data-n="Text_btn"]');
            if (tx) {
                tx.style.color = active ? '#ffe873' : '#e6d7b8';
                tx.style.textShadow = '0 1px 3px #000';
            }
        });
    }

    // 2 nút chân trang CSB gốc: Ghi chép cá nhân & Bộ sưu tập
    const styleFooterBtn = (btnName, textName, label, onClick) => {
        const b = ui.el(btnName);
        if (!b) return;
        const tx = b.querySelector(`[data-n="${textName}"]`);
        if (tx) {
            tx.textContent = label;
            tx.style.left = '8px';
            tx.style.width = '174px';
            tx.style.justifyContent = 'center';
            tx.style.fontSize = '19px';
        }
        ui.click(b, onClick);
    };
    styleFooterBtn('Button_records_show', 'Text_records_show', 'Ghi chép cá nhân', () => openVideoSubModal('personal', loadFeed));
    styleFooterBtn('Button_collect_show', 'Text_collect_show', 'Bộ sưu tập', () => openVideoSubModal('collect', loadFeed));
    ui.click('Button_back', closeVideo);

    const videoList = ui.el('ListView_video');
    const cardTpl = ui.el('Panel_video');
    const heroTpl = ui.el('Panel_hero');
    if (videoList) {
        videoList.style.display = 'flex';
        videoList.style.flexDirection = 'column';
        videoList.style.flexWrap = 'nowrap';
        videoList.style.alignItems = 'center';
        videoList.style.gap = '10px';
        videoList.style.overflowX = 'hidden';
        videoList.style.overflowY = 'auto';
        videoList.style.padding = '6px 0';
    }

    function renderFeedList() {
        const rawItems = lastFeed?.videos || [];
        const items = onlyVictory ? rawItems.filter(v => v.victory) : rawItems;
        ui.show('Image_no_list', items.length === 0);
        ui.text('Text_no_list_des', curTab === 'SPAR'
            ? 'Chưa có trận So Tài nào. Hãy vào Bạn bè / Chat để so tài!'
            : 'Chưa có bản phát lại nào ở mục này. Hãy chiến đấu để hệ thống tự ghi lại!');
        if (videoList && cardTpl && heroTpl) {
            videoList.innerHTML = '';
            const canPraiseReward = (lastFeed?.dailyPraiseUsed || 0) < (lastFeed?.dailyPraiseLimit || 3);
            const hasGuild = Boolean(lastFeed?.hasGuild);
            items.forEach(v => {
                videoList.appendChild(populateVideoCard(cardTpl, heroTpl, v, {
                    canPraiseReward,
                    hasGuild,
                    onRefresh: loadFeed,
                }));
            });
        }
    }

    async function loadFeed() {
        try {
            const feed = await GameApi.getOriginalVideos(curTab, onlyNearLevel);
            lastFeed = feed;
            if (regionPanel && typeof regionPanel._syncNearBtn === 'function') regionPanel._syncNearBtn();
            const used = Number(feed?.dailyPraiseUsed || 0);
            const limit = Number(feed?.dailyPraiseLimit || 3);
            const reward = Number(feed?.praiseGoldReward || 3000);
            // Chuẩn TAB_Describe[999] / [1611]
            const clickLabel = used >= limit
                ? 'Lượt thích hôm nay đã dùng hết'
                : `Lượt thích: ${used}/${limit} (+${fmtCompact(reward)} Vàng)`;
            const clickTxt = ui.text('Text_clickit', clickLabel);
            if (clickTxt) {
                clickTxt.style.left = '24px';
                clickTxt.style.width = '276px';
                clickTxt.style.justifyContent = 'flex-start';
                clickTxt.style.fontSize = '15px';
                clickTxt.style.color = used >= limit ? '#7b5431' : '#5d2b05';
                clickTxt.style.textShadow = 'none';
            }
            const recTx = ui.el('Button_records_show')?.querySelector('[data-n="Text_records_show"]');
            if (recTx) recTx.textContent = `Ghi chép (${feed?.personalCount ?? 0}/${feed?.maxPersonalRecords ?? 20})`;
            const colTx = ui.el('Button_collect_show')?.querySelector('[data-n="Text_collect_show"]');
            if (colTx) colTx.textContent = `Bộ sưu tập (${feed?.collectedCount ?? 0}/${feed?.maxCollectRecords ?? 20})`;
            renderFeedList();
        } catch (e) {
            showToast(e.message || 'Không tải được video phát lại.', true);
        }
    }

    syncTabs();
    await loadFeed();
    return ui;
}

export function closeVideo() {
    if (activeVideoUi) {
        try { activeVideoUi.close(); } catch { /* ignore */ }
        activeVideoUi = null;
    }
}
