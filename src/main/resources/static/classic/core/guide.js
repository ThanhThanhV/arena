// Classic — Lõi Hệ Thống Hướng Dẫn Người Chơi (mỗi chức năng chỉ hiện 1 lần duy nhất).
// Đồng bộ trạng thái bật/tắt & tiến độ với backend (/api/guide), tôn trọng công tắc server (`academy.guide.enabled`).

import { GameApi } from './api.js';
import { escapeHtml, showToast } from './state.js';
import { uiTex } from '../engine/csb-ui.js';
import { playButtonClick } from '../engine/audio.js';

const KEY_RE = /^[a-z0-9_-]{1,40}$/;
const DEFAULT_SPEAKER = 'Cố Vấn Emilia';
const DEFAULT_AVATAR = '/classic-game/res/icon/Support/support_1.png';
const CSS_ID = 'hvbv-guide-css';

const state = {
    loaded: false,
    serverEnabled: true,
    playerEnabled: true,
    effectiveEnabled: true,
    completed: new Set(),
};

let loadPromise = null;
let activeSession = null;
let guideGate = null; // trả false khi đang dẫn đường theo nhiệm vụ (core/journey.js)
const registry = new Map();

function normalizeKey(raw) {
    const k = String(raw || '').trim().toLowerCase();
    return KEY_RE.test(k) ? k : '';
}

function applyServerState(dto) {
    if (!dto || typeof dto !== 'object') return;
    state.loaded = true;
    state.serverEnabled = dto.serverEnabled !== false;
    state.playerEnabled = dto.playerEnabled !== false;
    state.effectiveEnabled = Boolean(dto.effectiveEnabled);
    state.completed = new Set(
        Array.isArray(dto.completedFeatures)
            ? dto.completedFeatures.map(normalizeKey).filter(Boolean)
            : []
    );
    emitGuideChanged();
}

function emitGuideChanged() {
    if (typeof document === 'undefined') return;
    document.dispatchEvent(new CustomEvent('classic:guide-changed', {
        detail: getGuideState(),
    }));
}

export function getGuideState() {
    return {
        loaded: state.loaded,
        serverEnabled: state.serverEnabled,
        playerEnabled: state.playerEnabled,
        effectiveEnabled: state.effectiveEnabled,
        completedFeatures: [...state.completed],
    };
}

export function isGuideServerEnabled() {
    return state.serverEnabled;
}

export function isGuidePlayerEnabled() {
    return state.playerEnabled;
}

export function isGuideEnabled() {
    return state.effectiveEnabled;
}

export function isGuideCompleted(featureKey) {
    const k = normalizeKey(featureKey);
    return k ? state.completed.has(k) : false;
}

export function shouldShowGuide(featureKey) {
    const k = normalizeKey(featureKey);
    if (!k) return false;
    return state.effectiveEnabled && !state.completed.has(k);
}

export function setGuideGate(fn) {
    guideGate = fn;
}

export function isGuideActive() {
    return Boolean(activeSession);
}

export async function loadGuideState(force = false) {
    if (state.loaded && !force) return getGuideState();
    if (loadPromise && !force) return loadPromise;
    loadPromise = GameApi.getGuideState()
        .then((dto) => {
            applyServerState(dto);
            return getGuideState();
        })
        .catch(() => getGuideState())
        .finally(() => {
            loadPromise = null;
        });
    return loadPromise;
}

export function initGuide(force = false) {
    return loadGuideState(force);
}

export async function setGuideEnabled(enabled) {
    const dto = await GameApi.setGuideEnabled(Boolean(enabled));
    applyServerState(dto);
    if (!state.effectiveEnabled && activeSession) {
        closeActiveGuide({ markComplete: false });
    }
    return getGuideState();
}

/**
 * Ô tích "Bỏ qua tất cả hướng dẫn": tích là tắt mọi hướng dẫn (dẫn đường tân thủ + từng chức năng), lưu theo người chơi.
 * Mở lại ở Cài đặt (UISpaceSetUp). `onOff` chạy sau khi đã tắt xong.
 */
export function createGuideOffBox(onOff = null) {
    ensureGuideCss();
    const box = document.createElement('div');
    box.className = 'hvg-off hvu-clickable';
    box.dataset.n = 'CheckBox_guide_off';
    box.setAttribute('role', 'checkbox');
    const icon = document.createElement('i');
    const text = document.createElement('span');
    text.textContent = 'Bỏ qua tất cả hướng dẫn';
    box.append(icon, text);
    const draw = (on) => {
        icon.style.backgroundImage = `url('${uiTex(on ? 'common_42.png' : 'common_43.png')}')`;
        box.setAttribute('aria-checked', String(on));
    };
    draw(false);
    let busy = false;
    box.addEventListener('click', async (ev) => {
        ev.stopPropagation();
        if (busy) return;
        busy = true;
        playButtonClick();
        draw(true);
        try {
            await setGuideEnabled(false);
            showToast('Đã tắt hướng dẫn. Mở lại: ảnh đại diện → Cài đặt.');
            onOff?.();
        } catch (e) {
            showToast(e.message || 'Không thể tắt hướng dẫn.', true);
        } finally {
            busy = false;
            draw(false); // ô được dùng lại khi mở hướng dẫn lần sau
        }
    });
    return box;
}

export async function markGuideCompleted(featureKey) {
    const k = normalizeKey(featureKey);
    if (!k) return getGuideState();
    const alreadyDone = state.completed.has(k);
    state.completed.add(k);
    emitGuideChanged();
    if (alreadyDone) return getGuideState();
    try {
        const dto = await GameApi.completeGuide(k);
        applyServerState(dto);
    } catch {
        // Giữ trạng thái hoàn thành cục bộ để tránh hiện lặp trong phiên
    }
    return getGuideState();
}

export async function resetAllGuides() {
    const dto = await GameApi.resetGuide();
    applyServerState(dto);
    return getGuideState();
}

export function registerFeatureGuide(featureKey, config) {
    const k = normalizeKey(featureKey);
    if (!k) throw new Error(`Mã hướng dẫn không hợp lệ: ${featureKey}`);
    registry.set(k, config);
}

export function getRegisteredFeatureGuides() {
    return [...registry.keys()];
}

export async function triggerFeatureGuide(featureKey, options = {}) {
    const k = normalizeKey(featureKey);
    if (!k) return false;
    const cfg = registry.get(k);
    if (!cfg) return false;
    return showFeatureGuide(k, cfg, options);
}

// ------------------------------------------------------------------ CSS lớp phủ hướng dẫn
const GUIDE_CSS = `
@keyframes hvgPulse {
    0%, 100% { box-shadow: 0 0 0 9999px rgba(8, 10, 22, 0.72), 0 0 0 3px #ffd36b, 0 0 18px rgba(255, 211, 107, 0.85); }
    50% { box-shadow: 0 0 0 9999px rgba(8, 10, 22, 0.72), 0 0 0 6px #fff1a8, 0 0 28px rgba(255, 211, 107, 1); }
}
@keyframes hvgBob {
    0%, 100% { transform: translate(-50%, 0); }
    50% { transform: translate(-50%, -8px); }
}
@keyframes hvgCardIn {
    0% { opacity: 0; transform: translateY(10px) scale(0.96); }
    100% { opacity: 1; transform: translateY(0) scale(1); }
}
.hvg-overlay {
    position: fixed;
    z-index: 9200;
    overflow: hidden;
    touch-action: manipulation;
    user-select: none;
    pointer-events: auto;
    font-family: 'HVBV-UTM', system-ui, -apple-system, sans-serif;
}
.hvg-backdrop {
    position: absolute;
    inset: 0;
    background: rgba(8, 10, 22, 0.72);
    pointer-events: auto;
}
.hvg-spotlight {
    position: absolute;
    border-radius: 12px;
    border: 2px solid #ffe484;
    background: transparent;
    pointer-events: none;
    animation: hvgPulse 1.5s ease-in-out infinite;
    transition: left 0.22s ease, top 0.22s ease, width 0.22s ease, height 0.22s ease;
    z-index: 2;
}
.hvg-spotlight.hvg-clickable {
    pointer-events: auto;
    cursor: pointer;
}
.hvg-pointer {
    position: absolute;
    z-index: 4;
    pointer-events: none;
    width: 34px;
    height: 34px;
    display: grid;
    place-items: center;
    animation: hvgBob 1.1s ease-in-out infinite;
    filter: drop-shadow(0 3px 6px rgba(0, 0, 0, 0.75));
}
.hvg-card-wrap {
    position: absolute;
    left: 14px;
    right: 14px;
    z-index: 5;
    display: flex;
    justify-content: center;
    pointer-events: none;
}
.hvg-card {
    width: 100%;
    max-width: 460px;
    border-radius: 16px;
    border: 2.5px solid #d99b38;
    background: linear-gradient(180deg, #fff9ea 0%, #f4e3be 100%);
    box-shadow: 0 12px 32px rgba(0, 0, 0, 0.65), inset 0 1px 0 rgba(255, 255, 255, 0.85);
    padding: 14px 16px 12px;
    color: #3d210a;
    pointer-events: auto;
    animation: hvgCardIn 0.18s ease-out both;
    box-sizing: border-box;
}
.hvg-head {
    display: flex;
    align-items: center;
    gap: 10px;
    margin-bottom: 10px;
}
.hvg-avatar {
    width: 52px;
    height: 52px;
    flex: 0 0 52px;
    border-radius: 50%;
    border: 2.5px solid #c98622;
    background: radial-gradient(circle at 35% 30%, #ffe8a8, #b86b14);
    overflow: hidden;
    display: grid;
    place-items: center;
    box-shadow: 0 2px 8px rgba(74, 34, 4, 0.35);
}
.hvg-avatar img {
    width: 100%;
    height: 100%;
    object-fit: cover;
    display: block;
}
.hvg-avatar-fallback {
    font-size: 24px;
    font-weight: 900;
    color: #fff6d6;
    text-shadow: 0 1px 3px #4a2204;
}
.hvg-meta {
    flex: 1;
    min-width: 0;
}
.hvg-speaker-row {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
}
.hvg-speaker {
    display: inline-block;
    padding: 2px 10px;
    border-radius: 999px;
    background: linear-gradient(180deg, #e08d1b, #b35a08);
    color: #fff8e1;
    font-size: 12px;
    font-weight: 800;
    letter-spacing: 0.2px;
    text-shadow: 0 1px 2px rgba(0, 0, 0, 0.45);
}
.hvg-step-badge {
    font-size: 12px;
    font-weight: 800;
    color: #8c4d0e;
    background: rgba(201, 134, 34, 0.16);
    padding: 2px 9px;
    border-radius: 999px;
    white-space: nowrap;
}
.hvg-title {
    margin-top: 4px;
    font-size: 16px;
    font-weight: 900;
    color: #5c2604;
    line-height: 1.25;
}
.hvg-body {
    font-size: 14px;
    line-height: 1.5;
    color: #3d210a;
    background: rgba(255, 255, 255, 0.52);
    border: 1px solid rgba(186, 134, 62, 0.35);
    border-radius: 10px;
    padding: 10px 12px;
    margin-bottom: 12px;
}
.hvg-body strong {
    color: #a63d00;
    font-weight: 900;
}
.hvg-actions {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
}
.hvg-actions-right {
    display: flex;
    align-items: center;
    gap: 8px;
}
.hvg-btn {
    border-radius: 10px;
    font-family: inherit;
    font-size: 13.5px;
    font-weight: 800;
    padding: 7px 14px;
    cursor: pointer;
    transition: transform 0.08s ease, filter 0.1s ease;
    white-space: nowrap;
}
.hvg-btn:active {
    transform: scale(0.95);
    filter: brightness(0.92);
}
.hvg-btn-skip {
    border: 1.5px solid #b59268;
    background: rgba(124, 86, 46, 0.12);
    color: #6b4622;
}
.hvg-btn-prev {
    border: 1.5px solid #c28832;
    background: #fff4d6;
    color: #7c4208;
}
.hvg-off {
    display: inline-flex;
    align-items: center;
    gap: .4em;
    padding: .3em .7em .3em .4em;
    border-radius: .5em;
    font: 700 1em/1.2 'HVBV-UTM', system-ui, sans-serif;
    white-space: nowrap;
    cursor: pointer;
    pointer-events: auto;
}
.hvg-off i {
    width: 1.8em;
    height: 1.8em;
    background: center / 100% 100% no-repeat;
}
.hvg-card .hvg-off {
    margin: -4px 0 8px;
    font-size: 14px;
    color: #6b4622;
}
.hvg-btn-next {
    border: 1.5px solid #ffe799;
    background: linear-gradient(180deg, #f2a922 0%, #c96c0a 100%);
    color: #fff;
    text-shadow: 0 1px 2px rgba(74, 34, 4, 0.75);
    box-shadow: 0 3px 8px rgba(154, 78, 6, 0.42);
}
`;

function ensureGuideCss() {
    if (typeof document === 'undefined' || document.getElementById(CSS_ID)) return;
    const style = document.createElement('style');
    style.id = CSS_ID;
    style.textContent = GUIDE_CSS;
    document.head.appendChild(style);
}

function formatRichText(text) {
    const escaped = escapeHtml(text || '');
    return escaped
        .replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>')
        .replace(/\n/g, '<br>');
}

function getShellRect() {
    const shell = document.querySelector('.phone-shell');
    if (shell) {
        const r = shell.getBoundingClientRect();
        if (r.width > 0 && r.height > 0) return r;
    }
    return {
        left: 0,
        top: 0,
        width: window.innerWidth,
        height: window.innerHeight,
        right: window.innerWidth,
        bottom: window.innerHeight,
    };
}

function resolveTarget(target, root) {
    if (!target) return null;
    try {
        if (typeof target === 'function') return target() || null;
        if (typeof target === 'string') {
            if (root && typeof root.querySelector === 'function') {
                const inside = root.querySelector(target);
                if (inside) return inside;
            }
            return document.querySelector(target);
        }
        if (target instanceof HTMLElement) return target.isConnected ? target : null;
    } catch {
        return null;
    }
    return null;
}

function isRectVisible(rect, shellRect) {
    if (!rect || rect.width < 2 || rect.height < 2) return false;
    return rect.right > shellRect.left + 2
        && rect.left < shellRect.right - 2
        && rect.bottom > shellRect.top + 2
        && rect.top < shellRect.bottom - 2;
}

async function waitForTarget(target, root, maxMs = 260) {
    const start = performance.now();
    while (performance.now() - start <= maxMs) {
        const el = resolveTarget(target, root);
        if (el) {
            const shellRect = getShellRect();
            const r = el.getBoundingClientRect();
            if (isRectVisible(r, shellRect)) return el;
        }
        if (maxMs <= 0) break;
        await new Promise((r) => requestAnimationFrame(r));
    }
    return resolveTarget(target, root);
}

export function closeActiveGuide({ markComplete = false } = {}) {
    if (!activeSession) return;
    const session = activeSession;
    activeSession = null;
    session.cleanup();
    if (markComplete && session.featureKey && !session.previewOnly) {
        markGuideCompleted(session.featureKey);
    }
}

/**
 * Hiển thị hướng dẫn từng bước cho 1 chức năng.
 * Mặc định chỉ hiển thị nếu server + người chơi đều bật hướng dẫn và chức năng này chưa từng xem.
 *
 * @param {string} featureKey Mã chức năng (vd: 'city', 'summon', 'hero_bag', 'line', ...)
 * @param {Array<object>|{title?:string,speaker?:string,avatar?:string,steps:Array<object>}} stepsOrConfig
 * @param {{force?:boolean,previewOnly?:boolean,root?:HTMLElement,delayMs?:number,onComplete?:Function,onSkip?:Function}} options
 * @returns {Promise<boolean>} true nếu đã mở hướng dẫn, false nếu bỏ qua
 */
export async function showFeatureGuide(featureKey, stepsOrConfig, options = {}) {
    const key = normalizeKey(featureKey);
    if (!key) return false;

    const config = Array.isArray(stepsOrConfig) ? { steps: stepsOrConfig } : (stepsOrConfig || {});
    const steps = Array.isArray(config.steps) ? config.steps.filter(Boolean) : [];
    if (!steps.length) return false;

    if (!options.force) {
        await loadGuideState(false);
        if (!shouldShowGuide(key) || (guideGate && !guideGate())) return false;
    }

    if (activeSession) {
        if (activeSession.featureKey === key) return false;
        if (!options.force) return false;
        closeActiveGuide({ markComplete: false });
    }

    if (options.delayMs > 0) {
        await new Promise((r) => setTimeout(r, options.delayMs));
        if (options.root && !options.root.isConnected) return false;
        if (!options.force && (!shouldShowGuide(key) || (guideGate && !guideGate()))) return false;
        if (activeSession && !options.force) return false;
    } else if (options.root && !options.root.isConnected) {
        return false;
    }

    ensureGuideCss();

    const overlay = document.createElement('div');
    overlay.className = 'hvg-overlay';
    overlay.dataset.guideFeature = key;
    overlay.setAttribute('role', 'dialog');
    overlay.setAttribute('aria-modal', 'true');

    const backdrop = document.createElement('div');
    backdrop.className = 'hvg-backdrop';

    const spotlight = document.createElement('div');
    spotlight.className = 'hvg-spotlight';
    spotlight.style.display = 'none';

    const pointer = document.createElement('div');
    pointer.className = 'hvg-pointer';
    pointer.style.display = 'none';
    pointer.innerHTML = `<svg width="32" height="32" viewBox="0 0 32 32" fill="none" aria-hidden="true">
        <path d="M16 4L27 17H20V28H12V17H5L16 4Z" fill="#ffd36b" stroke="#5c2604" stroke-width="2.4" stroke-linejoin="round"/>
    </svg>`;

    const cardWrap = document.createElement('div');
    cardWrap.className = 'hvg-card-wrap';

    overlay.append(backdrop, spotlight, pointer, cardWrap);
    document.body.appendChild(overlay);

    let stepIdx = 0;
    let currentTargetEl = null;
    let closed = false;
    let rafId = 0;

    const syncOverlayBounds = () => {
        const sr = getShellRect();
        overlay.style.left = `${sr.left}px`;
        overlay.style.top = `${sr.top}px`;
        overlay.style.width = `${sr.width}px`;
        overlay.style.height = `${sr.height}px`;
        return sr;
    };

    const positionSpotlightAndCard = (step) => {
        if (closed) return;
        const sr = syncOverlayBounds();
        const pad = Number(step.padding ?? 8);
        let hasTarget = false;
        let targetRelTop = 0;
        let targetRelBottom = 0;

        if (currentTargetEl && currentTargetEl.isConnected) {
            const tr = currentTargetEl.getBoundingClientRect();
            if (isRectVisible(tr, sr)) {
                hasTarget = true;
                const left = Math.max(4, tr.left - sr.left - pad);
                const top = Math.max(4, tr.top - sr.top - pad);
                const right = Math.min(sr.width - 4, tr.right - sr.left + pad);
                const bottom = Math.min(sr.height - 4, tr.bottom - sr.top + pad);
                const width = Math.max(24, right - left);
                const height = Math.max(24, bottom - top);

                backdrop.style.display = 'none';
                spotlight.style.display = 'block';
                spotlight.style.left = `${left}px`;
                spotlight.style.top = `${top}px`;
                spotlight.style.width = `${width}px`;
                spotlight.style.height = `${height}px`;
                spotlight.classList.toggle('hvg-clickable', Boolean(step.allowTargetClick));

                targetRelTop = top;
                targetRelBottom = top + height;

                const ptrX = Math.min(sr.width - 24, Math.max(24, left + width / 2));
                const showBelow = top < 54;
                pointer.style.display = 'grid';
                pointer.style.left = `${ptrX}px`;
                if (showBelow) {
                    pointer.style.top = `${Math.min(sr.height - 38, bottom + 6)}px`;
                    pointer.firstElementChild.style.transform = 'rotate(0deg)';
                } else {
                    pointer.style.top = `${Math.max(6, top - 38)}px`;
                    pointer.firstElementChild.style.transform = 'rotate(180deg)';
                }
            }
        }

        if (!hasTarget) {
            backdrop.style.display = 'block';
            spotlight.style.display = 'none';
            pointer.style.display = 'none';
        }

        const placement = step.placement || 'auto';
        cardWrap.style.top = '';
        cardWrap.style.bottom = '';
        cardWrap.style.transform = '';

        if (!hasTarget || placement === 'center') {
            cardWrap.style.top = '50%';
            cardWrap.style.transform = 'translateY(-50%)';
        } else if (placement === 'top') {
            cardWrap.style.top = '22px';
        } else if (placement === 'bottom') {
            cardWrap.style.bottom = '76px';
        } else {
            const targetCenterY = (targetRelTop + targetRelBottom) / 2;
            if (targetCenterY > sr.height * 0.5) {
                cardWrap.style.top = '24px';
            } else {
                cardWrap.style.bottom = '76px';
            }
        }
    };

    const finish = (skipped = false) => {
        if (closed) return;
        closeActiveGuide({ markComplete: true });
        if (skipped && typeof options.onSkip === 'function') options.onSkip(key);
        if (!skipped && typeof options.onComplete === 'function') options.onComplete(key);
    };

    const renderStep = async () => {
        if (closed) return;
        const step = steps[stepIdx];
        if (!step) {
            finish(false);
            return;
        }
        if (typeof step.onEnter === 'function') {
            try { await step.onEnter(stepIdx); } catch { /* bỏ qua lỗi hook */ }
        }
        if (closed) return;

        currentTargetEl = step.target
            ? await waitForTarget(step.target, options.root, step.waitForTargetMs ?? 260)
            : null;
        if (closed) return;

        const speaker = step.speaker || config.speaker || DEFAULT_SPEAKER;
        const avatar = step.avatar || config.avatar || DEFAULT_AVATAR;
        const title = step.title || config.title || 'Hướng Dẫn';
        const isLast = stepIdx >= steps.length - 1;
        const nextLabel = step.nextLabel || (isLast ? 'Đã hiểu' : 'Tiếp theo');

        cardWrap.innerHTML = '';
        const card = document.createElement('div');
        card.className = 'hvg-card';
        card.innerHTML = `
            <div class="hvg-head">
                <div class="hvg-avatar">
                    <img src="${escapeHtml(avatar)}" alt="${escapeHtml(speaker)}">
                </div>
                <div class="hvg-meta">
                    <div class="hvg-speaker-row">
                        <span class="hvg-speaker">${escapeHtml(speaker)}</span>
                        <span class="hvg-step-badge">Bước ${stepIdx + 1}/${steps.length}</span>
                    </div>
                    <div class="hvg-title">${escapeHtml(title)}</div>
                </div>
            </div>
            <div class="hvg-body">${formatRichText(step.text)}</div>
            <div class="hvg-actions">
                <button type="button" class="hvg-btn hvg-btn-skip" data-hvg="skip">Bỏ qua</button>
                <div class="hvg-actions-right">
                    ${stepIdx > 0 ? '<button type="button" class="hvg-btn hvg-btn-prev" data-hvg="prev">Quay lại</button>' : ''}
                    <button type="button" class="hvg-btn hvg-btn-next" data-hvg="next">${escapeHtml(nextLabel)}</button>
                </div>
            </div>
        `;

        const img = card.querySelector('.hvg-avatar img');
        if (img) {
            img.onerror = () => {
                const box = img.parentElement;
                if (box) box.innerHTML = '<span class="hvg-avatar-fallback">?</span>';
            };
        }

        card.querySelector('[data-hvg="skip"]')?.addEventListener('click', (ev) => {
            ev.stopPropagation();
            playButtonClick();
            finish(true);
        });
        card.querySelector('[data-hvg="prev"]')?.addEventListener('click', (ev) => {
            ev.stopPropagation();
            playButtonClick();
            if (stepIdx > 0) {
                stepIdx -= 1;
                renderStep();
            }
        });
        card.querySelector('[data-hvg="next"]')?.addEventListener('click', (ev) => {
            ev.stopPropagation();
            playButtonClick();
            if (isLast) finish(false);
            else {
                stepIdx += 1;
                renderStep();
            }
        });

        card.querySelector('.hvg-actions').before(createGuideOffBox());
        cardWrap.appendChild(card);

        spotlight.onclick = (ev) => {
            ev.stopPropagation();
            if (!step.allowTargetClick) return;
            playButtonClick();
            const el = currentTargetEl;
            if (isLast) {
                finish(false);
                if (el && el.isConnected) el.click();
            } else {
                if (el && el.isConnected) el.click();
                stepIdx += 1;
                renderStep();
            }
        };

        positionSpotlightAndCard(step);
    };

    const onResize = () => {
        if (!closed && steps[stepIdx]) positionSpotlightAndCard(steps[stepIdx]);
    };
    const onKeyDown = (ev) => {
        if (closed) return;
        if (ev.key === 'Escape') {
            ev.preventDefault();
            ev.stopImmediatePropagation();
            finish(true);
        } else if (ev.key === 'Enter' || ev.key === ' ') {
            const activeTag = document.activeElement?.tagName;
            if (activeTag === 'INPUT' || activeTag === 'TEXTAREA') return;
            ev.preventDefault();
            ev.stopImmediatePropagation();
            if (stepIdx >= steps.length - 1) finish(false);
            else {
                stepIdx += 1;
                renderStep();
            }
        }
    };

    const trackLoop = () => {
        if (closed) return;
        if (options.root && !options.root.isConnected) {
            closeActiveGuide({ markComplete: false });
            return;
        }
        if (currentTargetEl && steps[stepIdx]) {
            positionSpotlightAndCard(steps[stepIdx]);
        }
        rafId = requestAnimationFrame(trackLoop);
    };

    window.addEventListener('resize', onResize);
    window.addEventListener('keydown', onKeyDown, true);

    activeSession = {
        featureKey: key,
        previewOnly: Boolean(options.previewOnly),
        cleanup() {
            closed = true;
            if (rafId) cancelAnimationFrame(rafId);
            window.removeEventListener('resize', onResize);
            window.removeEventListener('keydown', onKeyDown, true);
            overlay.remove();
        },
    };

    syncOverlayBounds();
    await renderStep();
    if (!closed) rafId = requestAnimationFrame(trackLoop);
    return true;
}

if (typeof document !== 'undefined') {
    document.addEventListener('classic:auth-changed', () => {
        closeActiveGuide({ markComplete: false });
        loadGuideState(true);
    });
}

if (typeof window !== 'undefined') {
    window.__hvbvGuide = {
        getState: getGuideState,
        reload: () => loadGuideState(true),
        setEnabled: setGuideEnabled,
        complete: markGuideCompleted,
        reset: resetAllGuides,
        show: showFeatureGuide,
        trigger: triggerFeatureGuide,
        close: () => closeActiveGuide({ markComplete: false }),
        listRegistered: getRegisteredFeatureGuides,
    };
}

export const GuideEngine = {
    initGuide,
    loadGuideState,
    getGuideState,
    isGuideServerEnabled,
    isGuidePlayerEnabled,
    isGuideEnabled,
    isGuideCompleted,
    shouldShowGuide,
    isGuideActive,
    setGuideEnabled,
    markGuideCompleted,
    resetAllGuides,
    registerFeatureGuide,
    getRegisteredFeatureGuides,
    triggerFeatureGuide,
    showFeatureGuide,
    closeActiveGuide,
};
