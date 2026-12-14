// Điểm vào (entry) của giao diện game. bindEvents (mọi event listener), boot
// Code giao diện được tách theo tính năng trong thư mục js/app/ — xem CLAUDE.md để biết file nào chứa gì.

import { GameApi } from './api.js?v=hvbv125';
import { assetLoader, escapeHtml, fmtNum, refreshState, showToast, state, withActionLock } from './app/core.js';
import { refreshNotificationBadges, renderAll, switchHeroSubTab, switchTab, undockScreen, updateAfkTick } from './app/shell.js';
import { renderCodex, renderHeroes } from './app/heroes.js';
import { closeSkillDetailPopup } from './app/hero-skills.js';
import { closeHeroModal } from './app/hero-modal.js';
import { renderFormation } from './app/formation.js';
import { openAfkBenefitsModal, openQuickBattleModal } from './app/afk.js';
import { bindIdleEvents, showBattleHome } from './app/idle.js';
import { openForgeScreen } from './app/forge.js';
import { openTreasureScreen } from './app/treasure.js';
import { openFactionSummonScreen } from './app/faction-summon.js';
import { openBountyScreen } from './app/bounty.js';
import { announce, initExtras } from './app/extras.js';
import { openAuraPopup, openRecommendPopup } from './app/team-tools.js';
import { initLobbyEvents } from './app/lobby-events.js';
import { initSocialHub } from './app/social-hub.js';
import { initBattlePass } from './app/battle-pass.js';
import { battleRenderer, launchArenaReport, renderSummon, runNextStageOrFloor, setBattleExpanded, setSummonInfo, startStageBattle, syncBattleSpeedButton } from './app/battle.js';
import { switchPveSubTab } from './app/pve.js';
import { closeItemSelectModal } from './app/pickers.js';
import { closeComicConfirmModal, closeComicUpgradeModal, openComicConfirmModal } from './app/awaken-modals.js';
import { openFormationArtifactPickerModal } from './app/upgrade-modals.js';
import { openInventoryModal } from './app/inventory.js';
import { openShopModal, renderInventoryModal, renderShopModal } from './app/bag-shop.js';
import { openGuildModal, openPvpModal, renderGuildModal, renderPvpModal } from './app/social.js';
import { openAccountModal, openQuestsModal, openWelfareModal, renderQuestsModal, renderWelfareModal } from './app/account.js';


function bindEvents() {
    bindIdleEvents();
    // Epic 13: Tầm Bảo, Triệu Hồi Hệ, Lịch Luyện
    document.getElementById('btnOpenTreasure')?.addEventListener('click', () => openTreasureScreen());
    document.getElementById('btnOpenFactionSummon')?.addEventListener('click', () => openFactionSummonScreen('summon'));
    document.getElementById('btnIdleBounty')?.addEventListener('click', () => openBountyScreen());
    document.querySelectorAll('[data-nav]').forEach(btn => {
        btn.addEventListener('click', () => {
            if (btn.dataset.nav === 'battle') state.battleView = 'idle'; // Ra Trận = cảnh treo máy
            switchTab(btn.dataset.nav);
            if (btn.dataset.nav === 'heroes') switchHeroSubTab('heroes');
        });
    });

    document.querySelectorAll('.subtab-btn[data-herotab]').forEach(btn => {
        btn.addEventListener('click', () => switchHeroSubTab(btn.dataset.herotab));
    });

    document.querySelectorAll('[data-herotab-jump]').forEach(btn => {
        btn.addEventListener('click', () => {
            if (state.activeTab !== 'heroes') switchTab('heroes');
            switchHeroSubTab(btn.dataset.herotabJump);
        });
    });

    document.getElementById('btnShopGoWelfare')?.addEventListener('click', () => {
        undockScreen('shop');
        openWelfareModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnShopGoSummon')?.addEventListener('click', () => {
        undockScreen('shop');
        switchTab('summon');
    });

    document.querySelectorAll('[data-pvetab]').forEach(btn => {
        btn.addEventListener('click', () => switchPveSubTab(btn.dataset.pvetab));
    });

    document.querySelectorAll('[data-shoptab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.shopTab = btn.dataset.shoptab;
            document.querySelectorAll('[data-shoptab]').forEach(b => b.classList.toggle('active', b === btn));
            renderShopModal();
        });
    });

    document.getElementById('btnOpenInventory').addEventListener('click', () => {
        openInventoryModal().catch(e => showToast(e.message, true));
    });
    const navBagBtn = document.getElementById('btnNavBag');
    if (navBagBtn) navBagBtn.addEventListener('click', () => {
        openInventoryModal('items').catch(e => showToast(e.message, true));
    });
    const navGuildBtn = document.getElementById('btnNavGuild');
    if (navGuildBtn) navGuildBtn.addEventListener('click', () => {
        openGuildModal().catch(e => showToast(e.message, true));
    });
    const navArtBtn = document.getElementById('btnNavArtifacts');
    if (navArtBtn) navArtBtn.addEventListener('click', () => {
        switchTab('heroes');
        switchHeroSubTab('artifacts');
    });
    document.querySelectorAll('[data-open-welfare]').forEach(btn => {
        btn.addEventListener('click', () => openWelfareModal().catch(e => showToast(e.message, true)));
    });
    document.querySelectorAll('[data-open-shop]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.shopTab = btn.dataset.openShop || 'general';
            openShopModal().catch(e => showToast(e.message, true));
        });
    });
    document.querySelectorAll('[data-open-codex]').forEach(btn => {
        btn.addEventListener('click', () => {
            switchTab('heroes');
            switchHeroSubTab('codex');
        });
    });
    document.querySelectorAll('[data-open-equip-bag]').forEach(btn => {
        btn.addEventListener('click', () => openForgeScreen('equip')); // Epic 12 / BL-57: Đúc là màn riêng như bản gốc
    });
    document.querySelectorAll('[data-open-quests]').forEach(btn => {
        btn.addEventListener('click', () => openQuestsModal().catch(e => showToast(e.message, true)));
    });
    document.querySelectorAll('[data-open-pvp-rank]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.pvpTab = 'leaderboard';
            openPvpModal().catch(e => showToast(e.message, true));
        });
    });
    document.getElementById('btnCloseInventoryModal').addEventListener('click', () => undockScreen('bag'));
    document.getElementById('btnCloseItemSelectModal').addEventListener('click', () => {
        closeItemSelectModal();
    });
    document.querySelectorAll('.subtab-btn[data-invtab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.inventoryTab = btn.dataset.invtab;
            renderInventoryModal();
        });
    });

    document.getElementById('btnOpenShop').addEventListener('click', () => {
        openShopModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseShopModal').addEventListener('click', () => undockScreen('shop'));

    // Epic 8: PvP & Guild Modal events
    document.getElementById('btnOpenPvp').addEventListener('click', () => {
        openPvpModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnClosePvpModal').addEventListener('click', () => undockScreen('pvp'));
    document.querySelectorAll('[data-pvptab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.pvpTab = btn.dataset.pvptab;
            renderPvpModal();
        });
    });
    document.getElementById('btnClaimArenaDaily').addEventListener('click', () => withActionLock(async () => {
        try {
            const res = await GameApi.claimArenaDaily();
            showToast(res.message);
            await refreshState();
            state.pvpData = await GameApi.getArenaOverview();
            renderPvpModal();
        } catch (e) { showToast(e.message, true); }
    }));

    document.getElementById('btnOpenGuild').addEventListener('click', () => {
        openGuildModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseGuildModal').addEventListener('click', () => undockScreen('guild'));
    document.querySelectorAll('[data-guildtab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.guildTab = btn.dataset.guildtab;
            renderGuildModal();
        });
    });

    // Epic 9: Quest, Welfare/VIP & Account modal events
    document.getElementById('btnOpenQuests').addEventListener('click', () => {
        openQuestsModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseQuestModal').addEventListener('click', () => {
        document.getElementById('questModal').style.display = 'none';
    });
    document.querySelectorAll('[data-questtab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.questTab = btn.dataset.questtab;
            renderQuestsModal();
        });
    });

    document.getElementById('btnOpenWelfare').addEventListener('click', () => {
        openWelfareModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseWelfareModal').addEventListener('click', () => {
        document.getElementById('welfareModal').style.display = 'none';
    });
    document.querySelectorAll('[data-welfaretab]').forEach(btn => {
        btn.addEventListener('click', () => {
            state.welfareTab = btn.dataset.welfaretab;
            renderWelfareModal();
        });
    });

    document.getElementById('btnOpenAccount').addEventListener('click', () => {
        openAccountModal().catch(e => showToast(e.message, true));
    });
    document.getElementById('btnCloseAccountModal').addEventListener('click', () => {
        document.getElementById('accountModal').style.display = 'none';
    });
    document.getElementById('btnRefreshShop').addEventListener('click', () => withActionLock(async () => {
        const shop = state.shopData;
        const isPaid = shop && shop.refreshesUsedToday >= shop.freeRefreshLimit;
        if (isPaid) {
            const ok = await openComicConfirmModal({
                ribbonPrefix: 'Xác nhận',
                ribbonAccent: 'Làm Mới',
                sectionTitle: 'Làm mới Cửa Hàng',
                icon: '🔄',
                iconBg: 'linear-gradient(180deg,#bfdbfe,#3b82f6)',
                title: `Làm mới toàn bộ vật phẩm (${shop.paidRefreshGems}💎)`,
                desc: 'Đã hết lượt làm mới miễn phí hôm nay.',
                note: `Tiêu hao ${shop.paidRefreshGems} 💎 Kim Cương để làm mới lại tất cả mặt hàng.`,
                cancelLabel: 'Hủy',
                confirmLabel: `Làm mới (${shop.paidRefreshGems}💎)`,
                confirmTone: 'yellow'
            });
            if (!ok) return;
        }
        try {
            state.shopData = await GameApi.refreshShop();
            await refreshState();
            renderShopModal();
            showToast('Đã làm mới Cửa Hàng!');
        } catch (e) { showToast(e.message, true); }
    }));

    document.getElementById('btnGoPveModes').addEventListener('click', () => {
        state.battleView = 'list'; // Tháp Vô Tận → Mạo Hiểm
        switchTab('battle');
        switchPveSubTab('tower');
    });

    document.getElementById('btnGoArtifacts').addEventListener('click', (e) => {
        e.stopPropagation();
        openFormationArtifactPickerModal();
    });

    const btnFormRightArt = document.getElementById('btnFormRightArt');
    if (btnFormRightArt) {
        btnFormRightArt.addEventListener('click', () => {
            openFormationArtifactPickerModal();
        });
    }

    const btnArtGoForm = document.getElementById('btnArtifactsGoFormation');
    if (btnArtGoForm) {
        btnArtGoForm.addEventListener('click', () => {
            switchTab('formation');
        });
    }

    document.getElementById('btnLobbyQuickFight').addEventListener('click', () => {
        const nextStage = Math.min(state.data.stages.length, state.data.profile.highestClearedStage + 1);
        startStageBattle(nextStage);
    });

    document.querySelectorAll('.modal-backdrop').forEach(backdrop => {
        backdrop.addEventListener('click', (e) => {
            if (e.target === backdrop) {
                if (backdrop.id === 'itemSelectModal') {
                    closeItemSelectModal();
                } else if (backdrop.id === 'heroModal') {
                    closeHeroModal();
                } else {
                    backdrop.style.display = 'none';
                }
            }
        });
    });

    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
            const confirmModal = document.getElementById('hvConfirmModal');
            if (confirmModal && confirmModal.style.display !== 'none') {
                closeComicConfirmModal(false);
                return;
            }
            const upgModal = document.getElementById('hvUpgradeModal');
            if (upgModal && upgModal.style.display !== 'none') {
                closeComicUpgradeModal();
                return;
            }
            const skillPop = document.getElementById('skillDetailPopup');
            if (skillPop && skillPop.style.display !== 'none') {
                closeSkillDetailPopup();
                return;
            }
            const sumRate = document.getElementById('summonRatePopup');
            if (sumRate && sumRate.style.display !== 'none') {
                sumRate.style.display = 'none';
                return;
            }
            const sumCard = document.getElementById('summonResultCard');
            if (sumCard && sumCard.style.display !== 'none') {
                if (typeof summonSkipNow === 'function') {
                    summonSkipNow();
                } else {
                    cancelSummonReveal();
                    sumCard.style.display = 'none';
                }
                return;
            }
            const topPicker = document.getElementById('itemSelectModal');
            if (topPicker && topPicker.style.display !== 'none') {
                closeItemSelectModal();
                return;
            }
            const openBackdrops = Array.from(document.querySelectorAll('.modal-backdrop'))
                .filter(b => b.style.display !== 'none');
            const topModal = openBackdrops[openBackdrops.length - 1];
            if (topModal) {
                if (topModal.id === 'heroModal') {
                    closeHeroModal();
                } else {
                    topModal.style.display = 'none';
                }
            }
        }
    });

    // Epic 11 / BL-52: mở popup "Lợi ích treo máy" / "Tốc chiến" như bản gốc thay vì nhận ngay
    document.getElementById('btnClaimAfk').addEventListener('click', () => openAfkBenefitsModal());
    document.getElementById('btnQuickBattle').addEventListener('click', () => openQuickBattleModal());

    document.querySelectorAll('#heroFactionFilters .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#heroFactionFilters .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
            state.heroFactionFilter = chip.dataset.faction;
            renderHeroes();
        });
    });

    document.querySelectorAll('#codexFactionFilters .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#codexFactionFilters .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
            state.codexFactionFilter = chip.dataset.faction;
            renderCodex();
        });
    });

    document.querySelectorAll('#formationFactionFilters .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#formationFactionFilters .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
            state.formationFactionFilter = chip.dataset.faction;
            renderFormation();
        });
    });

    const toggleFormInfo = () => {
        const pop = document.getElementById('formInfoPop');
        if (pop) pop.style.display = pop.style.display === 'none' ? 'block' : 'none';
    };
    void toggleFormInfo; // Nhóm 2: thay khung nhỏ bằng popup Hào Quang & Khắc chế theo bản gốc
    document.getElementById('btnToggleFormAura')?.addEventListener('click', () => openAuraPopup());
    document.getElementById('btnToggleFormCounter')?.addEventListener('click', () => openAuraPopup());
    document.getElementById('btnHeroRecommend')?.addEventListener('click', () => openRecommendPopup());

    document.getElementById('btnAutoFormation')?.addEventListener('click', () => {
        const top5 = (state.data?.heroes || [])
            .slice()
            .sort((a, b) => ((b.stats?.combatPower || 0) - (a.stats?.combatPower || 0)) || (b.level - a.level))
            .slice(0, 5);
        state.draftSlots = new Array(5).fill(null);
        top5.forEach((hero, i) => { state.draftSlots[i] = hero.id; });
        state.formationDirty = true;
        renderFormation();
        showToast('Đã tự động xếp 5 anh hùng mạnh nhất! Nhấn "Lưu bày trận" để lưu.');
    });

    document.getElementById('btnClaimAllCodex').addEventListener('click', () => withActionLock(async () => {
        const claimable = (state.data?.codex || []).filter(c => c.canClaimReward);
        if (claimable.length === 0) return;
        try {
            let totalGained = 0;
            for (const c of claimable) {
                const res = await GameApi.claimCodexReward(c.templateCode);
                totalGained += res.gemsGained || 0;
            }
            showToast(`Đã nhận toàn bộ Đồ Giám (${claimable.length} tướng): +${fmtNum(totalGained)} 💎!`);
            await refreshState();
        } catch (e) {
            showToast(e.message, true);
        }
    }));

    document.getElementById('btnCloseHeroModal').addEventListener('click', () => {
        closeHeroModal();
    });

    document.getElementById('btnSaveFormation').addEventListener('click', () => withActionLock(async () => {
        try {
            const payload = {
                pattern: state.draftPattern,
                slots: state.draftSlots.map((heroInstanceId, slotIndex) => ({ slotIndex, heroInstanceId }))
            };
            state.data = await GameApi.updateFormation(payload);
            state.afkLoadedAt = Date.now();
            state.formationDirty = false;
            renderAll();
            showToast('Đã lưu đội hình & cập nhật Hào Quang!');
        } catch (e) {
            showToast(e.message, true);
        }
    }));

    const SUMMON_FACTION_ICONS = { SCIENCE: '⚙️', MAGIC: '✦', COMBAT: '✊', DEMON: '👁️', DIVINE: '☀️', CHAOS: '🌀' };
    const buildTarotCardHtml = (p, idx, startRevealed, isSingle) => {
        const stars = p.rarity === 'SSR' ? 5 : (p.rarity === 'SR' ? 4 : 3);
        const starIcons = '★'.repeat(stars);
        const fIco = SUMMON_FACTION_ICONS[p.faction] || '✦';
        const imgUrl = assetLoader.getHeroImage(p.assetKey)?.src || '';
        const media = imgUrl
            ? `<img src="${escapeHtml(imgUrl)}" alt="${escapeHtml(p.name)}" class="hv-tarot-img">`
            : `<div class="hv-tarot-fb" style="background:${p.factionColor}">${escapeHtml((p.name || '?')[0])}</div>`;
        const tagHtml = p.newHero
            ? `<span class="hv-tarot-tag is-new">MỚI</span>`
            : '';
        const is5Star = stars >= 5;
        return `
            <div class="hv-tarot-flip-slot${startRevealed ? ' is-revealed' : ' is-facedown'}${is5Star ? ' is-5star-slot' : ''}${isSingle ? ' is-single' : ''}" data-pull-idx="${idx}" data-rarity="${escapeHtml(p.rarity)}">
                <div class="hv-tarot-flipper">
                    <div class="hv-tarot-face hv-tarot-face-front">
                        <div class="hv-tarot-wrap${is5Star ? ' is-5star' : ''}${isSingle ? ' is-single' : ''}">
                            <div class="hv-tarot-card rarity-${escapeHtml(p.rarity)}${is5Star ? ' is-5star' : ''}${isSingle ? ' is-single' : ''}">
                                <div class="hv-tarot-inner">
                                    <div class="hv-tarot-art">
                                        ${media}
                                        <span class="hv-tarot-faction" style="background:${escapeHtml(p.factionColor || '#38bdf8')}">${fIco}</span>
                                        <span class="hv-tarot-spark">✦</span>
                                        ${tagHtml}
                                    </div>
                                    <div class="hv-tarot-ribbon"><span>${escapeHtml(p.name)}</span></div>
                                    <div class="hv-tarot-stars">${starIcons}</div>
                                </div>
                            </div>
                        </div>
                    </div>
                    <div class="hv-tarot-face hv-tarot-face-back">
                        <div class="hv-tarot-back-shell">
                            <div class="hv-tarot-back-inner">
                                <div class="hv-tarot-back-ring">✦</div>
                                <span class="hv-tarot-back-lbl">Academy</span>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        `;
    };

    let summonRevealToken = 0;
    let summonRevealTimers = [];
    let summonSkipNow = null;

    const cancelSummonReveal = () => {
        summonRevealToken++;
        for (const t of summonRevealTimers) clearTimeout(t);
        summonRevealTimers = [];
        summonSkipNow = null;
    };

    const renderSummonGridCards = (pulls, startRevealed) => {
        const grid = document.getElementById('summonResultGrid');
        if (!grid) return;
        grid.style.display = '';
        if (pulls.length === 10) {
            // Iconic Học Viện Bá Vương 3-4-3 staggered vertical diamond formation
            const leftCol = [1, 4, 7].map(i => buildTarotCardHtml(pulls[i], i, startRevealed, false)).join('');
            const midCol = [0, 3, 6, 9].map(i => buildTarotCardHtml(pulls[i], i, startRevealed, false)).join('');
            const rightCol = [2, 5, 8].map(i => buildTarotCardHtml(pulls[i], i, startRevealed, false)).join('');
            grid.className = 'hv-sum-tarot-formation is-ten';
            grid.innerHTML = `
                <div class="hv-tarot-col side-col">${leftCol}</div>
                <div class="hv-tarot-col center-col">${midCol}</div>
                <div class="hv-tarot-col side-col">${rightCol}</div>
            `;
        } else {
            grid.className = 'hv-sum-tarot-formation is-single-wrap';
            grid.innerHTML = pulls.map((p, idx) => buildTarotCardHtml(p, idx, startRevealed, pulls.length === 1)).join('');
        }
    };

    const finishSummonRevealImmediately = () => {
        cancelSummonReveal();
        const topBar = document.getElementById('summonFlipTopBar');
        const actions = document.getElementById('summonResultActions');
        const grid = document.getElementById('summonResultGrid');
        if (grid) {
            grid.querySelectorAll('.hv-tarot-flip-slot').forEach(slot => {
                slot.classList.remove('is-facedown', 'is-flipping');
                slot.classList.add('is-revealed');
            });
        }
        if (topBar) topBar.style.display = 'none';
        if (actions) actions.style.display = 'flex';
    };

    const playInGridCardByCardFlip = (pulls) => {
        cancelSummonReveal();
        const myToken = summonRevealToken;
        const topBar = document.getElementById('summonFlipTopBar');
        const counterEl = document.getElementById('summonRevealCounter');
        const actions = document.getElementById('summonResultActions');
        const grid = document.getElementById('summonResultGrid');

        // 1. Render ALL 10 (or 1) cards FACE-DOWN in their exact 3-4-3 positions
        renderSummonGridCards(pulls, false);
        if (topBar) topBar.style.display = 'flex';
        if (counterEl) counterEl.textContent = `Đang mở: 0 / ${pulls.length}`;
        if (actions) actions.style.display = 'none';

        let revealedCount = 0;
        const flipSlotElement = (slotEl) => {
            if (!slotEl || slotEl.classList.contains('is-revealed') || slotEl.classList.contains('is-flipping')) {
                return false;
            }
            slotEl.classList.remove('is-facedown');
            slotEl.classList.add('is-flipping');
            revealedCount++;
            if (counterEl) counterEl.textContent = `Đang mở: ${revealedCount} / ${pulls.length}`;

            const isSsr = slotEl.dataset.rarity === 'SSR';
            const settleTimer = setTimeout(() => {
                if (myToken !== summonRevealToken) return;
                slotEl.classList.remove('is-flipping');
                slotEl.classList.add('is-revealed');
            }, isSsr ? 780 : 620);
            summonRevealTimers.push(settleTimer);
            return true;
        };

        // Allow manual tap on any face-down card to flip it immediately too
        if (grid) {
            grid.querySelectorAll('.hv-tarot-flip-slot').forEach(slotEl => {
                slotEl.onclick = () => {
                    if (myToken !== summonRevealToken) return;
                    flipSlotElement(slotEl);
                    if (revealedCount >= pulls.length) {
                        const doneTimer = setTimeout(() => {
                            if (myToken !== summonRevealToken) return;
                            finishSummonRevealImmediately();
                        }, 650);
                        summonRevealTimers.push(doneTimer);
                    }
                };
            });
        }

        summonSkipNow = () => {
            if (myToken !== summonRevealToken) return;
            finishSummonRevealImmediately();
        };

        // 2. Flip cards sequentially 1 -> 10 (one card spins and reveals at a time)
        const flipNext = (idx) => {
            if (myToken !== summonRevealToken) return;
            if (idx >= pulls.length) {
                const doneTimer = setTimeout(() => {
                    if (myToken !== summonRevealToken) return;
                    finishSummonRevealImmediately();
                }, 420);
                summonRevealTimers.push(doneTimer);
                return;
            }
            const slotEl = grid?.querySelector(`.hv-tarot-flip-slot[data-pull-idx="${idx}"]`);
            const alreadyDone = !flipSlotElement(slotEl);
            const isSsr = pulls[idx]?.rarity === 'SSR';
            const stepDelay = alreadyDone ? 40 : (isSsr ? 860 : 520);
            const nextTimer = setTimeout(() => flipNext(idx + 1), stepDelay);
            summonRevealTimers.push(nextTimer);
        };

        // Brief pause so user clearly sees all 10 face-down cards before Card 1 begins spinning
        const startTimer = setTimeout(() => flipNext(0), 260);
        summonRevealTimers.push(startTimer);
    };

    const handleSummon = (count, redeemPoints = false) => withActionLock(async () => {
        try {
            const curHeroes = (state.data?.heroes || []).length;
            const maxSlots = state.data?.profile?.maxHeroSlots || 100;
            if (curHeroes + count > maxSlots) {
                showToast(`Kho tướng không đủ chỗ trống (${curHeroes}/${maxSlots}, cần ${count} ô trống)! Hãy Tách mảnh, Phân rã hoặc Thức Tỉnh bớt tướng.`, true);
                return;
            }
            const skipAnim = Boolean(document.getElementById('chkSummonSkip')?.checked);
            const res = redeemPoints
                ? await GameApi.redeemSummonPoints()
                : await GameApi.summon(count, state.summonBanner || 'PREMIUM');
            setSummonInfo(res.info);
            // Bản gốc: dòng thông báo "May mắn ập đến! … đã nhận được anh hùng 5 sao …"
            (res.pulls || []).filter(p => p.rarity === 'SSR').forEach(p => announce(
                `May mắn ập đến! <b>${escapeHtml(state.data?.profile?.username || 'Bạn')}</b> trong <b style="color:#f472b6">Triệu Hồi</b> đã nhận được anh hùng 5 sao <b style="color:#facc15">${escapeHtml(p.name)}</b>`));
            const card = document.getElementById('summonResultCard');
            const pulls = res.pulls || [];
            card.style.display = 'flex';

            if (skipAnim) {
                cancelSummonReveal();
                renderSummonGridCards(pulls, true);
                const topBar = document.getElementById('summonFlipTopBar');
                const actions = document.getElementById('summonResultActions');
                if (topBar) topBar.style.display = 'none';
                if (actions) actions.style.display = 'flex';
            } else {
                playInGridCardByCardFlip(pulls);
            }

            await refreshState();
            refreshNotificationBadges().catch(() => {});
        } catch (e) {
            showToast(e.message, true);
        }
    });

    document.getElementById('btnSkipSummonReveal')?.addEventListener('click', (e) => {
        e.stopPropagation();
        if (typeof summonSkipNow === 'function') summonSkipNow();
    });

    document.getElementById('btnSummon1').addEventListener('click', () => handleSummon(1));
    document.getElementById('btnSummon10').addEventListener('click', () => handleSummon(10));
    document.getElementById('btnSummonAgain10')?.addEventListener('click', () => handleSummon(10));
    document.getElementById('btnCloseSummonResult')?.addEventListener('click', () => {
        cancelSummonReveal();
        document.getElementById('summonResultCard').style.display = 'none';
    });
    document.getElementById('summonResultCard')?.addEventListener('click', (e) => {
        if (e.target.id === 'summonResultCard') {
            if (typeof summonSkipNow === 'function') {
                summonSkipNow();
            } else {
                cancelSummonReveal();
                e.target.style.display = 'none';
            }
        }
    });
    document.getElementById('btnSummonBack')?.addEventListener('click', () => switchTab('lobby'));
    document.getElementById('btnSummonToCodex')?.addEventListener('click', () => openRecommendPopup());
    const sumRatePop = document.getElementById('summonRatePopup');
    const openSumRates = () => { if (sumRatePop) sumRatePop.style.display = 'flex'; };
    document.getElementById('btnSummonRateInfo')?.addEventListener('click', openSumRates);
    document.getElementById('btnSummonPityInfo')?.addEventListener('click', () => {
        const info = state.summonInfo;
        if (info && info.summonPoints >= info.summonPointsGoal) {
            handleSummon(1, true);
        } else {
            const left = info ? info.summonPointsGoal - info.summonPoints : 1000;
            showToast(`💝 Điểm triệu hồi: còn ${fmtNum(Math.max(0, left))} điểm nữa đổi 1 anh hùng 5★ (Thường +1, Tình bạn +2, Cao cấp +20 mỗi lượt).`);
        }
    });
    document.querySelectorAll('#tab-summon .hv-sum-tab[data-sumtab]').forEach((btn) => {
        btn.addEventListener('click', () => {
            state.summonBanner = btn.dataset.sumtab;
            renderSummon();
        });
    });
    document.getElementById('btnCloseSummonRatePop')?.addEventListener('click', () => {
        if (sumRatePop) sumRatePop.style.display = 'none';
    });
    sumRatePop?.addEventListener('click', (e) => {
        if (e.target === sumRatePop) sumRatePop.style.display = 'none';
    });

    const summonBannerArt = {
        NORMAL: '/assets/heroes/mag_lyra.jpg?v=hd1024',
        PREMIUM: '/assets/heroes/div_tohka.jpg?v=hd1024',
        FRIENDSHIP: '/assets/heroes/div_gilgamesh.jpg?v=hd1024_gil2'
    };
    document.querySelectorAll('.hv-sum-tab').forEach(btn => {
        btn.addEventListener('click', () => {
            document.querySelectorAll('.hv-sum-tab').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');
            const img = document.getElementById('summonShowcaseImg');
            if (img) img.src = summonBannerArt[btn.dataset.sumtab] || summonBannerArt.PREMIUM;
        });
    });

    document.getElementById('btnBackToStages').addEventListener('click', () => {
        const mode = state.battleContext?.mode;
        battleRenderer?.stop();
        setBattleExpanded(false);
        showBattleHome();
        if (mode === 'arena') {
            switchTab('lobby');
            openPvpModal().catch(e => showToast(e.message, true));
        } else if (mode === 'guild_boss') {
            switchTab('lobby');
            openGuildModal().catch(e => showToast(e.message, true));
        }
    });

    document.getElementById('btnSpeedToggle').addEventListener('click', () => {
        state.speedMultiplier = state.speedMultiplier >= 3 ? 1 : state.speedMultiplier + 1;
        syncBattleSpeedButton();
        battleRenderer?.setSpeed(state.speedMultiplier);
    });

    document.getElementById('btnSkipBattle').addEventListener('click', () => {
        if (battleRenderer && !battleRenderer.completeDispatched) {
            battleRenderer.skipToEnd();
            return;
        }
        const modal = document.getElementById('battleResultModal');
        if (modal && state.lastReport) {
            modal.style.display = 'flex';
        }
    });

    document.getElementById('btnToggleBattleLog').addEventListener('click', () => {
        const box = document.getElementById('battleLogBox');
        box.style.display = box.style.display === 'none' ? 'block' : 'none';
    });

    document.getElementById('btnRetryStage').addEventListener('click', () => {
        const ctx = state.battleContext;
        if (!ctx) return;
        if (ctx.mode === 'campaign') startStageBattle(ctx.stageNumber);
        else if (ctx.mode === 'tower') withActionLock(async () => {
            try { launchArenaReport(await GameApi.battleEndlessTower(), { mode: 'tower' }); } catch (e) { showToast(e.message, true); }
        });
        else if (ctx.mode === 'faction') withActionLock(async () => {
            try { launchArenaReport(await GameApi.battleFactionTower(ctx.faction), { mode: 'faction', faction: ctx.faction }); } catch (e) { showToast(e.message, true); }
        });
        else if (ctx.mode === 'dungeon') withActionLock(async () => {
            try { launchArenaReport(await GameApi.battleDungeon(ctx.type, ctx.tier), ctx); } catch (e) { showToast(e.message, true); }
        });
        else if (ctx.mode === 'boss') withActionLock(async () => {
            try {
                const res = await GameApi.battleWorldBoss();
                launchArenaReport(res.report, { mode: 'boss', damageDealt: res.damageDealt, dailyTotalDamage: res.dailyTotalDamage });
            } catch (e) { showToast(e.message, true); }
        });
    });

    document.getElementById('btnNextStage').addEventListener('click', () => {
        runNextStageOrFloor(state.battleContext, state.lastReport);
    });
}

async function boot() {
    bindEvents();
    try {
        state.authStatus = await GameApi.getAuthMe();
    } catch {
        state.authStatus = null;
    }
    await refreshState();
    initExtras().catch(() => {});
    initLobbyEvents();
    initSocialHub();
    initBattlePass();
    setInterval(updateAfkTick, 1000);
    assetLoader.init().then(() => renderAll());
    refreshNotificationBadges().catch(() => {});
}

boot().catch(err => {
    console.error(err);
    showToast('Không thể khởi tạo dữ liệu game.', true);
});
