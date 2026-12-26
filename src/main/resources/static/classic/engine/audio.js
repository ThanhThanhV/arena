// Classic — Hệ thống Âm Thanh chuẩn bản gốc HVBV (AudioUtils.lua + TAB_Hero + TAB_EffectPerfor + TAB_HeartenVoice).
// Quản lý 3 kênh độc lập: Nhạc nền (BGM), Hiệu ứng (UI + Skill/Combat SFX), Ngữ âm (Giọng Tướng + Tiếp Ứng).
// Dùng WebAudio API (fetch + decodeAudioData + GainNode) cho cả BGM lẫn SFX/Voice để miễn nhiễm với header
// "audio/ogg;charset=UTF-8" + nosniff và loại bỏ hoàn toàn ERR_ABORTED khi chuyển cảnh.

import { openHvbvScreen } from './csb-ui.js';

const SETTINGS_KEY = 'hvbv_audio_settings_v1';
const LEGACY_MUTE_KEY = 'hvbv_battle_muted';
const MANIFEST_URL = new URL('../data/original-audio-map.json', import.meta.url).href;

const DEFAULT_SETTINGS = {
    music: true,
    effect: true,
    voice: true,
    musicVolume: 0.70,
    effectVolume: 0.90,
    voiceVolume: 1.00,
};

function loadSettings() {
    try {
        const raw = localStorage.getItem(SETTINGS_KEY);
        const parsed = raw ? JSON.parse(raw) : {};
        return {
            ...DEFAULT_SETTINGS,
            ...(parsed && typeof parsed === 'object' ? parsed : {}),
        };
    } catch {
        return { ...DEFAULT_SETTINGS };
    }
}

let settings = loadSettings();
let manifest = null;
let manifestPromise = null;

// WebAudio + Buffer Cache
let audioCtx = null;
let unlocked = false;
const bufferCache = new Map();       // url -> Promise<AudioBuffer|null>
const resolvedBuffers = new Map();   // url -> AudioBuffer (tra cứu đồng bộ 0ms để khớp tốc độ voice & animation)
const activeSfxNodes = new Set();    // active WebAudio BufferSource / HTMLAudio
let activeVoiceHandle = null;        // kênh thoại UI tướng / tiếp ứng (1 thoại tại 1 thời điểm như AudioUtils.stopEffect)
let activeSkillVoiceHandle = null;   // kênh BigSound chiến đấu (g_fight_effect_play['BigSound_Channel'] — 1 giọng hô chiêu tại 1 thời điểm)
let activeSkillHandle = null;        // kênh StartSound kỹ năng (StartSound_Channel như g_fight_effect_play['StartSound_Channel'])
let voiceChannelSeq = 0;             // tránh race condition khi decode async 2 thoại liên tiếp
let skillVoiceChannelSeq = 0;        // tránh race condition khi decode async 2 BigSound liên tiếp
let skillChannelSeq = 0;             // tránh race condition khi decode async 2 StartSound liên tiếp

// BGM state & stack (pick / afk / fight / login) — WebAudio BufferSource loop + GainNode + HTMLAudio fallback
let bgmNode = null;                  // { type: 'webaudio', source, gain, key, url, duration } | { type: 'html', audio, key, url }
const bgmHtmlPool = new Map();
let currentBgmKey = null;
let desiredBgmKey = null;
let bgmSeq = 0;
const bgmStack = [];

// Debounce & telemetry cho kiểm thử tự động & chẩn đoán thực tế
const lastPlayAt = new Map();
const history = [];
const MAX_HISTORY = 160;
const loadErrors = [];
const eventCounts = {};
const recentEvents = [];
let lastDecodeDur = 0;
let lastPlayMode = 'none';
let lastPlayErr = '';
let sfxSuccessCount = 0;
let canPlayOggResult = '';
/** iPhone chuyển sang 'interrupted' (không phải 'suspended') khi có cuộc gọi hoặc khóa máy; cả hai đều phải resume(). */
const isPaused = (ctx) => ctx.state === 'suspended' || ctx.state === 'interrupted';

try {
    if (typeof Audio !== 'undefined') {
        canPlayOggResult = new Audio().canPlayType('audio/ogg; codecs="vorbis"') || '';
    }
} catch { /* bỏ qua */ }

function isBgmActuallyPlaying() {
    if (!bgmNode) return false;
    if (bgmNode.type === 'webaudio') {
        return Boolean(audioCtx && audioCtx.state === 'running' && !bgmNode.stopped);
    }
    return Boolean(bgmNode.audio && !bgmNode.audio.paused && !bgmNode.audio.error);
}

function syncAudioDomTelemetry() {
    if (typeof document === 'undefined' || !document.documentElement) return;
    const root = document.documentElement;
    root.dataset.audioBgm = currentBgmKey || desiredBgmKey || '';
    root.dataset.audioDesiredBgm = desiredBgmKey || '';
    root.dataset.audioUnlocked = unlocked ? '1' : '0';
    root.dataset.audioMuted = isMutedAll() ? '1' : '0';
    root.dataset.audioErrors = String(loadErrors.length);
    root.dataset.audioManifest = manifest?.stats?.totalFiles ? String(manifest.stats.totalFiles) : '0';
    root.dataset.audioCounts = JSON.stringify(eventCounts);
    root.dataset.audioRecent = recentEvents.slice(-12).join(',');
    root.dataset.audioDiag = JSON.stringify({
        ctxState: audioCtx?.state || 'uninitialized',
        ctxTime: audioCtx ? Math.round(audioCtx.currentTime * 100) / 100 : 0,
        bgmPlaying: isBgmActuallyPlaying(),
        bgmMode: bgmNode?.type || 'none',
        bgmDur: bgmNode?.duration ? Math.round(bgmNode.duration * 10) / 10 : 0,
        sfxPlayed: sfxSuccessCount,
        lastDecodeDur: Math.round(lastDecodeDur * 100) / 100,
        lastPlayMode,
        lastPlayErr,
        canPlayOgg: canPlayOggResult,
    });
}

function recordEvent(kind, id, extra = {}) {
    history.push({ t: Date.now(), kind, id, ...extra });
    if (history.length > MAX_HISTORY) history.splice(0, history.length - MAX_HISTORY);
    eventCounts[kind] = (eventCounts[kind] || 0) + 1;
    recentEvents.push(`${kind}:${id}`);
    if (recentEvents.length > 24) recentEvents.splice(0, recentEvents.length - 24);
    syncAudioDomTelemetry();
}

function saveSettings() {
    try {
        localStorage.setItem(SETTINGS_KEY, JSON.stringify(settings));
        const allMuted = !settings.music && !settings.effect && !settings.voice;
        localStorage.setItem(LEGACY_MUTE_KEY, allMuted ? '1' : '0');
    } catch { /* bỏ qua nếu storage bị chặn */ }
    document.dispatchEvent(new CustomEvent('classic:audio-settings', { detail: { ...settings } }));
}

function ensureAudioContext() {
    if (typeof window === 'undefined') return null;
    if (!audioCtx) {
        const AC = window.AudioContext || window.webkitAudioContext;
        if (AC) {
            try { audioCtx = new AC(); } catch (err) {
                lastPlayErr = `AudioContext: ${err?.message || err}`;
                audioCtx = null;
            }
        }
    }
    if (audioCtx && isPaused(audioCtx)) {
        audioCtx.resume().then(() => syncAudioDomTelemetry()).catch(err => {
            lastPlayErr = `resume: ${err?.message || err}`;
            syncAudioDomTelemetry();
        });
    }
    return audioCtx;
}

async function ensureRunningAudioContext() {
    const ctx = ensureAudioContext();
    if (!ctx) return null;
    if (isPaused(ctx)) {
        try {
            await ctx.resume();
        } catch (err) {
            lastPlayErr = `resumeAsync: ${err?.message || err}`;
        }
    }
    syncAudioDomTelemetry();
    return ctx.state === 'running' ? ctx : null;
}

export async function loadAudioManifest() {
    if (manifest) return manifest;
    if (!manifestPromise) {
        manifestPromise = fetch(MANIFEST_URL, { cache: 'no-cache' })
            .then(r => (r.ok ? r.json() : null))
            .then(data => {
                manifest = data || {
                    bgm: {}, ui: {}, effect: {}, guide: {},
                    heroVoices: {}, hitSoundMap: {}, perforStartSounds: {}, perforHitSounds: {}, heroSkillSounds: {}, supportVoices: {},
                    stats: {},
                };
                syncAudioDomTelemetry();
                return manifest;
            })
            .catch(() => {
                manifest = {
                    bgm: {}, ui: {}, effect: {}, guide: {},
                    heroVoices: {}, hitSoundMap: {}, perforStartSounds: {}, perforHitSounds: {}, heroSkillSounds: {}, supportVoices: {},
                    stats: {},
                };
                syncAudioDomTelemetry();
                return manifest;
            });
    }
    return manifestPromise;
}

// Bắt đầu nạp manifest ngay khi module được import
loadAudioManifest();

function decodeAudioUrl(url) {
    if (!url) return Promise.resolve(null);
    if (bufferCache.has(url)) return bufferCache.get(url);
    const p = (async () => {
        try {
            const res = await fetch(url, { cache: 'force-cache' });
            if (!res.ok) {
                const msg = `HTTP ${res.status} ${url}`;
                loadErrors.push({ url, status: res.status, t: Date.now() });
                lastPlayErr = msg;
                syncAudioDomTelemetry();
                return null;
            }
            const arr = await res.arrayBuffer();
            const ctx = ensureAudioContext();
            if (!ctx) return null;
            // Giới hạn bộ đệm tránh phình RAM (giữ tối đa 220 buffer cho trận 6v6 đủ BigSound + StartSound, luôn giữ BGM)
            if (bufferCache.size > 220) {
                for (const oldKey of bufferCache.keys()) {
                    if (oldKey !== url && !oldKey.includes('/bgm/')) {
                        bufferCache.delete(oldKey);
                        resolvedBuffers.delete(oldKey);
                        break;
                    }
                }
            }
            const decoded = await ctx.decodeAudioData(arr.slice(0));
            if (decoded && decoded.duration > 0) {
                lastDecodeDur = decoded.duration;
                resolvedBuffers.set(url, decoded);
            }
            return decoded;
        } catch (err) {
            const msg = `decode(${url}): ${err?.message || err}`;
            loadErrors.push({ url, error: msg, t: Date.now() });
            lastPlayErr = msg;
            bufferCache.delete(url);
            resolvedBuffers.delete(url);
            syncAudioDomTelemetry();
            return null;
        }
    })();
    bufferCache.set(url, p);
    return p;
}

function resolveHandleDone(h) {
    if (h && typeof h._resolveDone === 'function') {
        const fn = h._resolveDone;
        h._resolveDone = null;
        fn();
    }
}

function stopHandle(h) {
    if (!h) return;
    if (h._fadeTimer) {
        clearTimeout(h._fadeTimer);
        h._fadeTimer = null;
    }
    try {
        if (h.type === 'webaudio') {
            h.stopped = true;
            h.source.onended = null;
            h.source.stop(0);
            h.source.disconnect();
            h.gain.disconnect();
        } else if (h.type === 'html') {
            h.stopped = true;
            h.audio.pause();
            h.audio.currentTime = 0;
        }
    } catch { /* bỏ qua */ }
    activeSfxNodes.delete(h);
    resolveHandleDone(h);
}

function fadeOutHandle(h, fadeMs = 120) {
    if (!h || h.stopped) return;
    const ms = Math.max(20, Math.min(400, Number(fadeMs) || 120));
    if (h._fadeTimer) {
        clearTimeout(h._fadeTimer);
        h._fadeTimer = null;
    }
    try {
        if (h.type === 'webaudio' && audioCtx && h.gain) {
            const now = audioCtx.currentTime;
            const curVol = Math.max(0.001, Number(h.gain.gain.value) || 0.001);
            h.gain.gain.cancelScheduledValues(now);
            h.gain.gain.setValueAtTime(curVol, now);
            h.gain.gain.linearRampToValueAtTime(0.0001, now + ms / 1000);
            h._fadeTimer = setTimeout(() => {
                if (activeVoiceHandle === h) activeVoiceHandle = null;
                if (activeSkillVoiceHandle === h) activeSkillVoiceHandle = null;
                if (activeSkillHandle === h) activeSkillHandle = null;
                stopHandle(h);
            }, ms + 16);
            return;
        }
    } catch { /* fallback stop ngay */ }
    if (activeVoiceHandle === h) activeVoiceHandle = null;
    if (activeSkillVoiceHandle === h) activeSkillVoiceHandle = null;
    if (activeSkillHandle === h) activeSkillHandle = null;
    stopHandle(h);
}

async function playUrl(url, { volume = 1, channel = 'sfx', playbackRate = 1, meta = null, voiceSeq = null } = {}) {
    if (!url) return null;
    const clampedVol = Math.max(0, Math.min(1, Number(volume) || 0));
    if (clampedVol <= 0.001) return null;
    const safeRate = Math.max(0.75, Math.min(1.48, Number(playbackRate) || 1));

    const myVoiceSeq = channel === 'voice' ? (voiceSeq != null ? voiceSeq : ++voiceChannelSeq) : 0;
    const mySkillVoiceSeq = channel === 'skill_voice' ? ++skillVoiceChannelSeq : 0;
    const mySkillSeq = channel === 'skill' ? ++skillChannelSeq : 0;
    if (channel === 'voice' && myVoiceSeq !== voiceChannelSeq) return null;
    if (channel === 'voice' && activeVoiceHandle) {
        stopHandle(activeVoiceHandle);
        activeVoiceHandle = null;
    } else if (channel === 'skill_voice' && activeSkillVoiceHandle) {
        // Chuẩn APK gốc (Hearten.lua:88-93 & Hero.lua:754-759): BigSound_Channel chỉ giữ 1 voice tại 1 thời điểm
        fadeOutHandle(activeSkillVoiceHandle, 60);
        activeSkillVoiceHandle = null;
    } else if (channel === 'skill' && activeSkillHandle) {
        stopHandle(activeSkillHandle);
        activeSkillHandle = null;
    }

    // Ưu tiên WebAudio (chờ ctx.resume() hoàn tất thay vì bỏ qua trên cú click đầu tiên!)
    const ctx = await ensureRunningAudioContext();
    if (channel === 'voice' && myVoiceSeq !== voiceChannelSeq) return null;
    if (channel === 'skill_voice' && mySkillVoiceSeq !== skillVoiceChannelSeq) return null;
    if (channel === 'skill' && mySkillSeq !== skillChannelSeq) return null;
    if (ctx) {
        const buf = resolvedBuffers.get(url) || await decodeAudioUrl(url);
        if (channel === 'voice' && myVoiceSeq !== voiceChannelSeq) return null;
        if (channel === 'skill_voice' && mySkillVoiceSeq !== skillVoiceChannelSeq) return null;
        if (channel === 'skill' && mySkillSeq !== skillChannelSeq) return null;
        if (buf && ctx.state === 'running') {
            try {
                // Nếu có thoại/chiêu mới hơn vừa chiếm kênh trong lúc đang decode, bỏ bản cũ
                if (channel === 'voice' && activeVoiceHandle) stopHandle(activeVoiceHandle);
                if (channel === 'skill_voice' && activeSkillVoiceHandle) stopHandle(activeSkillVoiceHandle);
                if (channel === 'skill' && activeSkillHandle) stopHandle(activeSkillHandle);

                const src = ctx.createBufferSource();
                const gain = ctx.createGain();
                src.buffer = buf;
                src.playbackRate.value = safeRate;
                gain.gain.value = clampedVol;
                src.connect(gain);
                gain.connect(ctx.destination);
                let _resolveDone = null;
                const donePromise = new Promise(r => { _resolveDone = r; });
                const durationSec = Number(buf.duration) || 0;
                const effectiveDurationMs = Math.round((durationSec / safeRate) * 1000);
                const handle = {
                    type: 'webaudio', source: src, gain, channel, url, meta,
                    stopped: false, durationSec, playbackRate: safeRate,
                    effectiveDurationMs, startedAt: performance.now(),
                    donePromise, _resolveDone,
                };
                activeSfxNodes.add(handle);
                if (channel === 'voice') activeVoiceHandle = handle;
                else if (channel === 'skill_voice') activeSkillVoiceHandle = handle;
                else if (channel === 'skill') activeSkillHandle = handle;
                src.onended = () => {
                    handle.stopped = true;
                    activeSfxNodes.delete(handle);
                    if (activeVoiceHandle === handle) activeVoiceHandle = null;
                    if (activeSkillVoiceHandle === handle) activeSkillVoiceHandle = null;
                    if (activeSkillHandle === handle) activeSkillHandle = null;
                    resolveHandleDone(handle);
                };
                src.start(0);
                sfxSuccessCount += 1;
                lastPlayMode = 'webaudio';
                syncAudioDomTelemetry();
                return handle;
            } catch (err) {
                lastPlayErr = `webaudioStart: ${err?.message || err}`;
            }
        }
    }

    // Fallback HTMLAudioElement (nếu WebAudio bị trình duyệt chặn/không khả dụng)
    try {
        const a = new Audio(url);
        a.volume = clampedVol;
        a.preload = 'auto';
        a.playbackRate = safeRate;
        if ('preservesPitch' in a) a.preservesPitch = true;
        let _resolveDone = null;
        const donePromise = new Promise(r => { _resolveDone = r; });
        const handle = {
            type: 'html', audio: a, channel, url, meta,
            stopped: false, durationSec: 0, playbackRate: safeRate,
            effectiveDurationMs: 0, startedAt: performance.now(),
            donePromise, _resolveDone,
        };
        activeSfxNodes.add(handle);
        if (channel === 'voice') activeVoiceHandle = handle;
        else if (channel === 'skill_voice') activeSkillVoiceHandle = handle;
        else if (channel === 'skill') activeSkillHandle = handle;
        const cleanup = () => {
            handle.stopped = true;
            activeSfxNodes.delete(handle);
            if (activeVoiceHandle === handle) activeVoiceHandle = null;
            if (activeSkillVoiceHandle === handle) activeSkillVoiceHandle = null;
            if (activeSkillHandle === handle) activeSkillHandle = null;
            resolveHandleDone(handle);
        };
        a.addEventListener('loadedmetadata', () => {
            if (Number.isFinite(a.duration) && a.duration > 0) {
                handle.durationSec = a.duration;
                handle.effectiveDurationMs = Math.round((a.duration / safeRate) * 1000);
            }
        }, { once: true });
        a.addEventListener('ended', cleanup, { once: true });
        a.addEventListener('error', () => {
            lastPlayErr = `htmlAudioErr(${url}): code=${a.error?.code || 'unknown'}`;
            cleanup();
            syncAudioDomTelemetry();
        }, { once: true });
        const playP = a.play();
        if (playP && typeof playP.then === 'function') {
            playP.then(() => {
                sfxSuccessCount += 1;
                lastPlayMode = 'html';
                syncAudioDomTelemetry();
            }).catch(err => {
                lastPlayErr = `htmlPlay(${url}): ${err?.name || err?.message || err}`;
                cleanup();
                syncAudioDomTelemetry();
            });
        }
        return handle;
    } catch (err) {
        lastPlayErr = `htmlInit: ${err?.message || err}`;
        syncAudioDomTelemetry();
        return null;
    }
}

/** Mỗi bài nhạc nền giải nén tốn 30–65 MB PCM: chỉ giữ bài đang phát, bài khác giải nén lại khi cần. */
function releaseOtherBgm(keepUrl) {
    for (const key of [...bufferCache.keys()]) {
        if (key !== keepUrl && key.includes('/bgm/')) {
            bufferCache.delete(key);
            resolvedBuffers.delete(key);
        }
    }
}

// ------------------------------------------------------------------ 1. NHẠC NỀN (BGM — WebAudio Loop + HTMLAudio Fallback)
function stopActiveBgmNode() {
    if (!bgmNode) return;
    try {
        if (bgmNode.type === 'webaudio') {
            bgmNode.stopped = true;
            bgmNode.source.onended = null;
            bgmNode.source.stop(0);
            bgmNode.source.disconnect();
            bgmNode.gain.disconnect();
        } else if (bgmNode.type === 'html') {
            bgmNode.audio.pause();
        }
    } catch { /* bỏ qua */ }
    bgmNode = null;
}

function updateActiveBgmVolume() {
    if (!bgmNode) return;
    const v = Math.max(0, Math.min(1, settings.musicVolume));
    try {
        if (bgmNode.type === 'webaudio' && bgmNode.gain && audioCtx) {
            bgmNode.gain.gain.setTargetAtTime(v, audioCtx.currentTime, 0.04);
        } else if (bgmNode.type === 'html' && bgmNode.audio) {
            bgmNode.audio.volume = v;
        }
    } catch { /* bỏ qua */ }
}

/**
 * Phát nhạc nền kiểu giải nén dần (thẻ audio đọc từ blob, nối vào WebAudio) thay vì bung cả bài thành PCM: đỡ 30–65 MB mỗi bài.
 * Dùng blob nên vẫn miễn nhiễm với header Content-Type / nosniff. Trình duyệt không cho phát thì trả null để dùng cách cũ.
 */
async function openBgmStream(ctx, url) {
    let blobUrl = '';
    let el = null;
    try {
        const res = await fetch(url, { cache: 'force-cache' });
        if (!res.ok) return null;
        blobUrl = URL.createObjectURL(new Blob([await res.arrayBuffer()], { type: 'audio/ogg' }));
        el = new Audio(blobUrl);
        el.loop = true;
        const gain = ctx.createGain();
        gain.gain.value = 0;
        const node = ctx.createMediaElementSource(el);
        node.connect(gain);
        gain.connect(ctx.destination);
        const close = () => {
            el.pause();
            el.removeAttribute('src');
            el.load();
            URL.revokeObjectURL(blobUrl);
        };
        await el.play();
        return { gain, element: el, duration: el.duration || 0, source: { onended: null, stop: close, disconnect: () => node.disconnect() } };
    } catch (err) {
        lastPlayErr = `bgmStream: ${err?.name || err}`;
        try { el?.pause(); } catch { /* bỏ qua */ }
        if (blobUrl) URL.revokeObjectURL(blobUrl);
        return null;
    }
}

async function startBgmTrack(name, seq) {
    const m = await loadAudioManifest();
    if (seq !== bgmSeq) return false;
    const url = m?.bgm?.[name];
    if (!url) return false;
    if (!settings.music) {
        desiredBgmKey = name;
        stopActiveBgmNode();
        syncAudioDomTelemetry();
        return false;
    }
    if (bgmNode && bgmNode.key === name && isBgmActuallyPlaying()) {
        updateActiveBgmVolume();
        currentBgmKey = name;
        syncAudioDomTelemetry();
        return true;
    }
    // Tạm dừng bài cũ trước khi phát bài mới
    stopActiveBgmNode();
    currentBgmKey = name;
    syncAudioDomTelemetry();

    if (document.hidden) return false;

    // Ưu tiên WebAudio BGM (miễn nhiễm với Content-Type audio/ogg;charset=UTF-8 & nosniff & ERR_ABORTED)
    const ctx = await ensureRunningAudioContext();
    if (seq !== bgmSeq || !settings.music || document.hidden) return false;
    if (ctx) {
        const stream = ctx.state === 'running' ? await openBgmStream(ctx, url) : null;
        if (seq !== bgmSeq || !settings.music || document.hidden) {
            if (stream) { stream.source.stop(); stream.source.disconnect(); stream.gain.disconnect(); }
            return false;
        }
        if (stream) {
            stopActiveBgmNode();
            stream.gain.gain.value = Math.max(0, Math.min(1, settings.musicVolume));
            bgmNode = { type: 'webaudio', ...stream, key: name, url, stopped: false };
            releaseOtherBgm('');
            currentBgmKey = name;
            lastPlayMode = 'webaudio';
            syncAudioDomTelemetry();
            return true;
        }
        const buf = await decodeAudioUrl(url);
        if (seq !== bgmSeq || !settings.music || document.hidden) return false;
        if (buf && ctx.state === 'running') {
            try {
                stopActiveBgmNode();
                const src = ctx.createBufferSource();
                const gain = ctx.createGain();
                src.buffer = buf;
                src.loop = true;
                gain.gain.value = Math.max(0, Math.min(1, settings.musicVolume));
                src.connect(gain);
                gain.connect(ctx.destination);
                bgmNode = { type: 'webaudio', source: src, gain, key: name, url, duration: buf.duration, stopped: false };
                src.start(0);
                releaseOtherBgm(url);
                currentBgmKey = name;
                lastPlayMode = 'webaudio';
                syncAudioDomTelemetry();
                return true;
            } catch (err) {
                lastPlayErr = `bgmWebAudio: ${err?.message || err}`;
            }
        }
    }

    // Fallback HTMLAudioElement nếu AudioContext chưa được mở khóa (sẽ tự bật lại bằng WebAudio ngay khi user chạm!)
    try {
        let a = bgmHtmlPool.get(name);
        if (!a) {
            a = new Audio(url);
            a.loop = true;
            a.preload = 'auto';
            a.addEventListener('error', () => {
                lastPlayErr = `bgmHtmlErr(${name}): code=${a.error?.code || 'unknown'}`;
                syncAudioDomTelemetry();
            });
            bgmHtmlPool.set(name, a);
        }
        a.volume = Math.max(0, Math.min(1, settings.musicVolume));
        bgmNode = { type: 'html', audio: a, key: name, url, duration: a.duration || 0 };
        currentBgmKey = name;
        const p = a.play();
        if (p && typeof p.then === 'function') {
            p.then(() => {
                if (bgmNode && bgmNode.audio === a) bgmNode.duration = a.duration || 0;
                lastPlayMode = 'html';
                syncAudioDomTelemetry();
            }).catch(err => {
                lastPlayErr = `bgmHtmlPlay(${name}): ${err?.name || err?.message || err}`;
                syncAudioDomTelemetry();
            });
        }
        syncAudioDomTelemetry();
        return true;
    } catch (err) {
        lastPlayErr = `bgmInit: ${err?.message || err}`;
        syncAudioDomTelemetry();
        return false;
    }
}

export function playBgm(name) {
    if (!name) return;
    desiredBgmKey = name;
    currentBgmKey = name;
    const seq = ++bgmSeq;
    recordEvent('bgm', name, { enabled: settings.music });
    if (!settings.music) {
        stopActiveBgmNode();
        syncAudioDomTelemetry();
        return;
    }
    if (bgmNode && bgmNode.key === name && isBgmActuallyPlaying()) {
        updateActiveBgmVolume();
        syncAudioDomTelemetry();
        return;
    }
    startBgmTrack(name, seq);
}

/** Đẩy BGM tạm thời lên stack (vd vào trận 'fight') và khôi phục BGM trước đó khi thoát. */
export function pushBgm(name) {
    if (desiredBgmKey) bgmStack.push(desiredBgmKey);
    playBgm(name);
}

export function popBgm(fallback = 'pick') {
    const prev = bgmStack.pop() || fallback;
    playBgm(prev);
}

export function stopBgm() {
    stopActiveBgmNode();
    syncAudioDomTelemetry();
}

// ------------------------------------------------------------------ 2. HIỆU ỨNG UI (res/music/ui/*.ogg)
export function playUiSfx(key, { debounceMs = 0, volumeScale = 1 } = {}) {
    if (!key) return;
    const now = performance.now();
    if (debounceMs > 0) {
        const prev = lastPlayAt.get(`ui:${key}`) || 0;
        if (now - prev < debounceMs) return;
        lastPlayAt.set(`ui:${key}`, now);
    }
    recordEvent('ui_sfx', key, { enabled: settings.effect });
    if (!settings.effect) return;
    loadAudioManifest().then(m => {
        const url = m?.ui?.[key];
        if (!url) return;
        playUrl(url, { volume: settings.effectVolume * volumeScale, channel: 'sfx' });
    });
}

export function playButtonClick() {
    playUiSfx('click', { debounceMs: 55, volumeScale: 0.78 });
}

export function playRewardSfx() {
    playUiSfx('ui_getgoodsmall', { debounceMs: 120, volumeScale: 0.92 });
}

export function playLevelUpSfx(isBreakthrough = false) {
    playUiSfx(isBreakthrough ? 'ui_herolevelup' : 'characterlvup', { debounceMs: 120, volumeScale: 0.95 });
}

export function playBattleResultSfx(victory) {
    playUiSfx(victory ? 'win' : 'lose', { debounceMs: 250, volumeScale: 0.98 });
}

// ------------------------------------------------------------------ 3. ÂM THANH TƯỚNG & TIẾP ỨNG (Voice)
function extractModelKey(heroOrId) {
    if (!heroOrId) return '';
    if (typeof heroOrId === 'string') {
        const clean = heroOrId.replace(/^sanim_/, '');
        return /^\d{5,6}(?:_\d+)?$/.test(clean) ? clean : '';
    }
    if (typeof heroOrId === 'object') {
        const mid = heroOrId.selectedModelId || heroOrId.modelId || heroOrId.model || heroOrId.assetKey;
        if (typeof mid === 'string') {
            const clean = mid.replace(/^sanim_/, '');
            if (/^\d{5,6}(?:_\d+)?$/.test(clean)) return clean;
        }
    }
    return '';
}

function normalizeHeroId(heroOrId) {
    if (heroOrId == null) return null;
    if (typeof heroOrId === 'number' && Number.isFinite(heroOrId)) {
        const s = String(Math.trunc(heroOrId));
        return s.length === 6 ? s.slice(0, 5) : (/^\d{5}$/.test(s) ? s : null);
    }
    if (typeof heroOrId === 'string') {
        const clean = heroOrId.replace(/^(?:sanim_|ORIGINAL_)/i, '').split('_')[0];
        if (/^\d{5,6}$/.test(clean)) return clean.slice(0, 5);
        const m = heroOrId.match(/\d{5,6}/);
        return m ? m[0].slice(0, 5) : null;
    }
    if (typeof heroOrId === 'object') {
        const raw = heroOrId.originalHeroId ?? heroOrId.heroId ?? heroOrId.id;
        if (raw != null && /^\d{5,6}$/.test(String(raw))) return String(raw).slice(0, 5);
        const tpl = heroOrId.templateCode;
        if (typeof tpl === 'string') {
            const tm = tpl.match(/\d{5,6}/);
            if (tm) return tm[0].slice(0, 5);
        }
        const mid = heroOrId.selectedModelId || heroOrId.modelId || heroOrId.model || heroOrId.assetKey;
        if (mid) {
            const s = String(mid).replace(/^sanim_/, '').split('_')[0];
            if (/^\d{5,6}$/.test(s)) return s.slice(0, 5);
        }
    }
    return null;
}

export function playHeroVoice(heroOrId, { debounceMs = 150, volumeScale = 1 } = {}) {
    const heroId = normalizeHeroId(heroOrId);
    if (!heroId) return;
    const now = performance.now();
    if (debounceMs > 0) {
        const prev = lastPlayAt.get(`hero_vo:${heroId}`) || 0;
        if (now - prev < debounceMs) return;
        lastPlayAt.set(`hero_vo:${heroId}`, now);
    }
    const seq = ++voiceChannelSeq;
    if (activeVoiceHandle) {
        stopHandle(activeVoiceHandle);
        activeVoiceHandle = null;
    }
    loadAudioManifest().then(m => {
        if (seq !== voiceChannelSeq) return;
        const key = m?.heroVoices?.[heroId];
        if (!key) return;
        const url = m?.ui?.[key];
        if (!url) return;
        recordEvent('hero_voice', key, { heroId, enabled: settings.voice });
        if (!settings.voice) return;
        playUrl(url, { volume: settings.voiceVolume * volumeScale, channel: 'voice', voiceSeq: seq });
    });
}

export function playStoryVoice(key, { volumeScale = 1 } = {}) {
    if (!key) return;
    const seq = ++voiceChannelSeq;
    if (activeVoiceHandle) {
        stopHandle(activeVoiceHandle);
        activeVoiceHandle = null;
    }
    recordEvent('story_voice', key, { enabled: settings.voice });
    if (!settings.voice) return;
    loadAudioManifest().then(m => {
        if (seq !== voiceChannelSeq) return;
        const url = m?.ui?.[key];
        if (!url) return;
        playUrl(url, { volume: settings.voiceVolume * volumeScale, channel: 'voice', voiceSeq: seq });
    });
}

export function playSupportVoice(heartenId, sceneType = 1, voiceIndex = null) {
    const hid = String(Number(heartenId) || 0);
    const st = String(Number(sceneType) || 1);
    if (!hid || hid === '0') return;
    const seq = ++voiceChannelSeq;
    if (activeVoiceHandle) {
        stopHandle(activeVoiceHandle);
        activeVoiceHandle = null;
    }
    loadAudioManifest().then(m => {
        if (seq !== voiceChannelSeq) return;
        const group = m?.supportVoices?.[hid]?.[st] || m?.supportVoices?.[hid]?.['1'];
        if (!Array.isArray(group) || !group.length) return;
        const idx = voiceIndex == null
            ? Math.floor(Math.random() * group.length)
            : Math.abs(Number(voiceIndex)) % group.length;
        const chosen = group[idx];
        const url = chosen ? m?.ui?.[chosen.id] : null;
        if (!url) return;
        recordEvent('support_voice', chosen.id, { heartenId: hid, sceneType: st, enabled: settings.voice });
        if (!settings.voice) return;
        playUrl(url, { volume: settings.voiceVolume, channel: 'voice', voiceSeq: seq });
    });
}

export function stopVoice() {
    voiceChannelSeq += 1;
    if (activeVoiceHandle) {
        stopHandle(activeVoiceHandle);
        activeVoiceHandle = null;
    }
}

export function fadeOutVoice(fadeMs = 120) {
    if (activeVoiceHandle && !activeVoiceHandle.stopped) {
        fadeOutHandle(activeVoiceHandle, fadeMs);
    }
}

export function stopCombatAudio() {
    skillChannelSeq += 1;
    skillVoiceChannelSeq += 1;
    if (activeSkillHandle) {
        stopHandle(activeSkillHandle);
        activeSkillHandle = null;
    }
    if (activeSkillVoiceHandle) {
        stopHandle(activeSkillVoiceHandle);
        activeSkillVoiceHandle = null;
    }
    [...activeSfxNodes].forEach(h => {
        if (h.channel === 'skill_voice' || h.channel === 'skill') stopHandle(h);
    });
    stopVoice();
}

/** Giữ nguyên playbackRate = 1.0 ở mọi tốc độ (×1/×2/×3) để giọng nhân vật KHÔNG bao giờ bị bóp méo cao độ. */
function computeSkillVoiceRate() {
    return 1.0;
}

// ------------------------------------------------------------------ 4. ÂM THANH THI TRIỂN KỸ NĂNG & CHIẾN ĐẤU (chuẩn 100% Hero.lua:651-670,751-761 + AudioUtils.lua:112-136)
// Chuẩn Hero.lua gốc: khi ra chiêu phát 2 kênh độc lập từ res/music/effect/:
//   1) BigSound_Channel (channel='voice'): CHỈ phát đúng file giọng chiêu thức res/music/effect/<BigSound>.ogg/.mp3.
//      Tuyệt đối KHÔNG lấy nhầm thoại màn chi tiết tướng res/music/ui/ui_<heroId>.ogg ghép vào chiêu thức!
//   2) StartSound_Channel (channel='skill'): phát đúng hiệu ứng chiêu thức res/music/effect/StartSound_<StartSound>.ogg.
export function playSkillCastAudio({
    heroId,
    modelId,
    templateCode,
    perforId,
    actionKind = 'ACTIVE_SKILL',
    isFirstStage = true,
    speed = 1,
    expectedDurationSec = 0,
} = {}) {
    const hid = normalizeHeroId(heroId || templateCode || modelId);
    const perfAction = actionKind === 'ULTIMATE' ? 'ult'
        : actionKind === 'BASIC_ATTACK' ? 'att'
            : actionKind === 'CHASE' ? 'chase'
                : 'skill';
    const spd = Math.max(1, Number(speed) || 1);

    const reqVoiceSeq = voiceChannelSeq;
    const reqSkillSeq = skillChannelSeq;

    return loadAudioManifest().then(async m => {
        if (!m) return { voicePlaying: false, voiceDurationMs: 0, voiceDone: Promise.resolve(), bigKey: null, playbackRate: 1 };
        const voiceCanceled = voiceChannelSeq !== reqVoiceSeq;
        const skillCanceled = skillChannelSeq !== reqSkillSeq;
        if (voiceCanceled && skillCanceled) {
            return { voicePlaying: false, voiceDurationMs: 0, voiceDone: Promise.resolve(), bigKey: null, playbackRate: 1 };
        }
        const pidKey = perforId ? String(perforId) : '';
        const cleanModel = extractModelKey(modelId);

        // 1. Tra cứu StartSound -> HitSound chuẩn TAB_EffectPerfor (Hero.lua:662-670 & 1945-1953)
        // Khi tướng/chiêu không có file StartSound_<id>.ogg trong APK (85/97 tướng đánh thường dùng HitSound 1..11),
        // tự động dùng đúng nhóm âm thanh vũ khí/nguyên tố đã ánh xạ trong perforHitSounds/heroSkillSounds (không cắt ngang stage 2..N).
        let soundKey = null;
        let soundSource = null;
        if (pidKey) {
            if (m.perforStartSounds?.[pidKey]) {
                soundKey = m.perforStartSounds[pidKey];
                soundSource = 'start';
            } else if (m.perforHitSounds?.[pidKey]) {
                soundKey = m.perforHitSounds[pidKey];
                soundSource = 'hit';
            } else if (isFirstStage) {
                soundKey = (cleanModel && m.heroSkillSounds?.[cleanModel]?.[perfAction])
                    || (hid && m.heroSkillSounds?.[hid]?.[perfAction])
                    || (cleanModel && m.heroSkillSounds?.[cleanModel]?.att)
                    || (hid && m.heroSkillSounds?.[hid]?.att)
                    || null;
                if (soundKey) soundSource = 'hero_fallback';
            }
        } else if (isFirstStage) {
            soundKey = (cleanModel && m.heroSkillSounds?.[cleanModel]?.[perfAction])
                || (hid && m.heroSkillSounds?.[hid]?.[perfAction])
                || (cleanModel && m.heroSkillSounds?.[cleanModel]?.att)
                || (hid && m.heroSkillSounds?.[hid]?.att)
                || null;
            if (soundKey) soundSource = 'hero_fallback';
        }
        if (!soundKey && actionKind === 'BASIC_ATTACK' && isFirstStage && m.hitSoundMap?.['1']) {
            soundKey = m.hitSoundMap['1'];
            soundSource = 'basic_default';
        }
        const sfxUrl = (soundKey && m.effect?.[soundKey]) ? m.effect[soundKey] : null;

        // 2. Tra cứu đúng giọng hô chiêu thức BigSound (Hero.lua:751-761 & Hearten.lua:85-95 -> res/music/effect/<BigSound>.ogg/.mp3)
        // Phát ở tốc độ 1.0× (không bóp méo khi bật ×2/×3) trên 1 kênh 'skill_voice' (BigSound_Channel): voice mới sẽ fade-out voice cũ.
        const bigId = pidKey ? Number(m.perforMeta?.[pidKey]?.big || 0) : 0;
        const exactBigKey = (isFirstStage && bigId > 0 && m.effect?.[String(bigId)]) ? String(bigId) : null;
        const bigUrl = exactBigKey ? m.effect[exactBigKey] : null;

        // Tránh lặp chồng cùng 1 câu thoại trong thời gian cực ngắn (<450ms, vd phản kích trùng câu liên tiếp)
        const nowTs = performance.now();
        let dupRecentVoice = false;
        if (exactBigKey) {
            const prevSame = lastPlayAt.get(`skill_vo:${exactBigKey}`) || 0;
            if (nowTs - prevSame < 450) {
                dupRecentVoice = true;
            }
        }
        const willPlayVoice = Boolean(!voiceCanceled && bigUrl && settings.voice && !dupRecentVoice);

        let voiceHandleP = Promise.resolve(null);
        const voiceRate = computeSkillVoiceRate();
        if (!voiceCanceled && exactBigKey && bigUrl && !dupRecentVoice) {
            lastPlayAt.set(`skill_vo:${exactBigKey}`, nowTs);
            recordEvent('skill_voice', exactBigKey, { heroId: hid, perforId: pidKey || null, actionKind, speed: spd, enabled: settings.voice });
            if (settings.voice) {
                voiceHandleP = playUrl(bigUrl, {
                    volume: settings.voiceVolume,
                    channel: 'skill_voice',
                    playbackRate: 1.0,
                    meta: { bigKey: exactBigKey, actionKind, speed: spd },
                });
            }
        }

        if (!skillCanceled && soundKey && sfxUrl) {
            recordEvent('skill_cast', soundKey, { heroId: hid, perforId: pidKey || null, actionKind, soundSource, pairedVoice: exactBigKey || null, enabled: settings.effect });
            if (settings.effect) {
                const sfxRate = spd >= 3 ? 1.18 : (spd >= 2 ? 1.08 : 1.0);
                const volScale = willPlayVoice ? 0.80 : (actionKind === 'BASIC_ATTACK' && soundSource !== 'start' ? 0.92 : 1);
                playUrl(sfxUrl, {
                    volume: settings.effectVolume * volScale,
                    channel: 'skill',
                    playbackRate: sfxRate,
                });
            }
        }

        const vh = await voiceHandleP;
        if (vh && !vh.stopped) {
            return {
                voicePlaying: true,
                voiceDurationMs: vh.effectiveDurationMs || 0,
                voiceDone: vh.donePromise || Promise.resolve(),
                handle: vh,
                bigKey: exactBigKey,
                playbackRate: vh.playbackRate || voiceRate,
            };
        }
        return { voicePlaying: false, voiceDurationMs: 0, voiceDone: Promise.resolve(), handle: null, bigKey: exactBigKey, playbackRate: voiceRate };
    }).catch(() => ({ voicePlaying: false, voiceDurationMs: 0, voiceDone: Promise.resolve(), handle: null, bigKey: null, playbackRate: 1 }));
}

/** Phát HitSound chuẩn TAB_EffectPerfor.HitSound (Weapon.lua:238-246, vd HitSound_2.ogg cho Ảo Hóa 60008..60013). */
export function playPerforHitSound(perforId, { speed = 1 } = {}) {
    const pidKey = perforId ? String(perforId) : '';
    if (!pidKey) return;
    const spd = Math.max(1, Number(speed) || 1);
    const reqSkillSeq = skillChannelSeq;
    loadAudioManifest().then(m => {
        if (!m || skillChannelSeq !== reqSkillSeq) return;
        const hitKey = m.perforHitSounds?.[pidKey];
        const hitUrl = hitKey ? m.effect?.[hitKey] : null;
        if (!hitKey || !hitUrl) return;
        recordEvent('skill_hit', hitKey, { perforId: pidKey, speed: spd, enabled: settings.effect });
        if (!settings.effect) return;
        const sfxRate = spd >= 3 ? 1.18 : (spd >= 2 ? 1.08 : 1.0);
        playUrl(hitUrl, {
            volume: settings.effectVolume * 0.92,
            channel: 'sfx',
            playbackRate: sfxRate,
        });
    });
}

/** Giữ export tương thích ngược — KHÔNG cắt hay fadeOut giọng chiêu thức để mọi voice luôn phát trọn vẹn (cho phép chồng nhau ở ×2/×3). */
export async function waitForSkillVoiceFinish(_voiceInfoPromise, _opts = {}) {
    return;
}

/** Nạp & giải mã trước đúng bộ BigSound + StartSound của một chiêu thức trước frame 0 (độ trễ = 0ms). */
export async function ensureSkillAudioLoaded(pfObj) {
    if (!pfObj) return;
    const m = await loadAudioManifest();
    if (!m) return;
    const urls = new Set();
    const collect = (pf) => {
        if (!pf) return;
        if (pf.pid) {
            const pidKey = String(pf.pid);
            const bigId = m.perforMeta?.[pidKey]?.big;
            if (bigId && m.effect?.[String(bigId)]) urls.add(m.effect[String(bigId)]);
            const startKey = m.perforStartSounds?.[pidKey];
            if (startKey && m.effect?.[startKey]) urls.add(m.effect[startKey]);
            const hitKey = m.perforHitSounds?.[pidKey];
            if (hitKey && m.effect?.[hitKey]) urls.add(m.effect[hitKey]);
        }
        if (Array.isArray(pf.stages)) pf.stages.forEach(collect);
    };
    collect(pfObj);
    const pending = [...urls].filter(u => !resolvedBuffers.has(u));
    if (!pending.length) return;
    await Promise.all(pending.map(u => decodeAudioUrl(u).catch(() => null)));
}

function resolveSkillVoiceKey(m, skillOrBigId) {
    const key = String(Number(skillOrBigId) || '').trim();
    if (!key || !m?.effect) return null;
    // Ưu tiên ánh xạ chính xác theo perforMeta[skillId + '10'/'20'/'30'].big để chiêu 1 & Tuyệt kỹ (chiêu 3) phát đúng voice riêng biệt như trong trận!
    for (const suf of ['10', '20', '30', '15', '11', '35']) {
        const big = m.perforMeta?.[key + suf]?.big;
        if (big && m.effect[String(big)]) return String(big);
    }
    if (m.effect[key]) return key;
    for (const suf of ['10', '20', '30', '15', '11', '35']) {
        if (m.effect[key + suf]) return key + suf;
    }
    return null;
}

/** Kiểm tra một skillId / BigSound ID có file giọng chiêu thức (BigSound) trong manifest hay không. */
export async function hasSkillVoice(skillOrBigId) {
    const m = await loadAudioManifest();
    return Boolean(resolveSkillVoiceKey(m, skillOrBigId));
}

/** Phát thử giọng hô chiêu thức (BigSound) trực tiếp từ màn chi tiết kỹ năng (UITipsSkill). */
export async function playSkillVoice(skillOrBigId) {
    const m = await loadAudioManifest();
    const resolved = resolveSkillVoiceKey(m, skillOrBigId);
    const url = resolved ? m.effect[resolved] : null;
    if (!url) return false;
    recordEvent('skill_voice_preview', resolved, { enabled: settings.voice });
    if (!settings.voice) return false;
    playUrl(url, {
        volume: settings.voiceVolume,
        channel: 'voice',
        playbackRate: 1,
        meta: { bigKey: resolved, actionKind: 'PREVIEW' },
    });
    return true;
}

export function preloadBattleAudio(units = [], fx = null, extraPerforIds = []) {
    loadAudioManifest().then(m => {
        if (!m) return;
        // Ưu tiên nạp BigSound (voice hô chiêu) & StartSound của TOÀN BỘ tướng + Thần Khí ra trận TRƯỚC để độ trễ = 0ms ở mọi lượt!
        const skillUrls = new Set();
        const secondaryUrls = new Set();
        if (m.ui?.win) secondaryUrls.add(m.ui.win);
        if (m.ui?.lose) secondaryUrls.add(m.ui.lose);
        if (m.hitSoundMap?.['1'] && m.effect?.[m.hitSoundMap['1']]) {
            skillUrls.add(m.effect[m.hitSoundMap['1']]);
        }
        const addPfAudio = (pf) => {
            if (!pf) return;
            if (pf.pid) {
                const pidKey = String(pf.pid);
                const bigId = m.perforMeta?.[pidKey]?.big;
                if (bigId && m.effect?.[String(bigId)]) skillUrls.add(m.effect[String(bigId)]);
                const startKey = m.perforStartSounds?.[pidKey];
                if (startKey && m.effect?.[startKey]) skillUrls.add(m.effect[startKey]);
                const hitKey = m.perforHitSounds?.[pidKey];
                if (hitKey && m.effect?.[hitKey]) skillUrls.add(m.effect[hitKey]);
            }
            if (Array.isArray(pf.stages)) pf.stages.forEach(addPfAudio);
        };
        if (Array.isArray(extraPerforIds)) {
            extraPerforIds.forEach(pid => { if (pid) addPfAudio({ pid }); });
        }
        for (const u of units) {
            const hid = normalizeHeroId(u);
            const mk = extractModelKey(u);
            // Nạp sẵn toàn bộ BigSound + StartSound_*.ogg đúng theo từng PerforID (kể cả chiêu đa giai đoạn)
            const perfObj = (fx && mk && fx[mk]) || (fx && hid && fx[hid]) || null;
            if (perfObj && typeof perfObj === 'object') {
                Object.values(perfObj).forEach(addPfAudio);
            }
            const skMap = (mk && m.heroSkillSounds?.[mk]) || (hid && m.heroSkillSounds?.[hid]) || null;
            if (skMap) {
                Object.values(skMap).forEach(k => { if (m.effect?.[k]) skillUrls.add(m.effect[k]); });
            }
            const vKey = hid ? m.heroVoices?.[hid] : null;
            if (vKey && m.ui?.[vKey]) secondaryUrls.add(m.ui[vKey]);
        }
        const ordered = [...skillUrls, ...secondaryUrls];
        ordered.slice(0, 180).forEach(url => { decodeAudioUrl(url).catch(() => {}); });
    });
}

// Giữ export tương thích ngược — tắt hẳn tiếng bíp oscillator 8-bit giả vốn không tồn tại trong APK gốc.
export function playBattleSynthSfx(_kind) {
    return;
}

// ------------------------------------------------------------------ 5. CÀI ĐẶT ÂM THANH & BẬT/TẮT
export function getAudioSettings() {
    return { ...settings };
}

export function isMutedAll() {
    return !settings.music && !settings.effect && !settings.voice;
}

export function setAudioSettings(patch = {}) {
    const prevMusic = settings.music;
    settings = {
        ...settings,
        ...(typeof patch.music === 'boolean' ? { music: patch.music } : {}),
        ...(typeof patch.effect === 'boolean' ? { effect: patch.effect } : {}),
        ...(typeof patch.voice === 'boolean' ? { voice: patch.voice } : {}),
        ...(typeof patch.musicVolume === 'number' ? { musicVolume: Math.max(0, Math.min(1, patch.musicVolume)) } : {}),
        ...(typeof patch.effectVolume === 'number' ? { effectVolume: Math.max(0, Math.min(1, patch.effectVolume)) } : {}),
        ...(typeof patch.voiceVolume === 'number' ? { voiceVolume: Math.max(0, Math.min(1, patch.voiceVolume)) } : {}),
    };
    saveSettings();

    if (!settings.music) {
        stopActiveBgmNode();
    } else {
        updateActiveBgmVolume();
        if (!prevMusic || !isBgmActuallyPlaying()) {
            if (desiredBgmKey) startBgmTrack(desiredBgmKey, ++bgmSeq);
        }
    }
    if (!settings.effect) {
        [...activeSfxNodes].forEach(h => { if (h.channel !== 'voice' && h.channel !== 'skill_voice') stopHandle(h); });
    }
    if (!settings.voice) {
        [...activeSfxNodes].forEach(h => { if (h.channel === 'skill_voice') stopHandle(h); });
        stopVoice();
    }
    syncAudioDomTelemetry();
    return getAudioSettings();
}

export function toggleMuteAll() {
    const next = isMutedAll();
    return setAudioSettings({ music: next, effect: next, voice: next });
}

export async function openAudioSettings() {
    const ui = await openHvbvScreen('UISpaceSetUp');
    [
        'Panel_line', 'Image_4', 'Image_4_0', 'Image_4_1',
        'CheckBox_fit', 'CheckBox_quality', 'Button_bug', 'Button_code',
        'Image_26', 'Text_server', 'Text_server_des', 'Image_9',
        'Button_switching', 'Button_quit', 'Button_community',
        'Button_language', 'Button_binding', 'Button_faq',
        'Text_speedup', 'Image_speedup',
        'Panel_speed_button_1', 'Panel_speed_button_4', 'Panel_speed_button_12',
        'Image_speedgo1', 'Image_speedgo4', 'Image_speedgo12', 'Panel_goods',
    ].forEach(n => ui.all(n).forEach(el => ui.hide(el)));

    ui.text('Text_sound_des', 'Cài đặt âm thanh');
    ui.text('Text_music', 'Nhạc nền');
    ui.text('Text_soundeffect', 'Hiệu ứng');
    ui.text('Text_sound', 'Ngữ âm');

    const syncChecks = () => {
        const st = getAudioSettings();
        ui.check('CheckBox_music', st.music);
        ui.check('CheckBox_soundeffect', st.effect);
        ui.check('CheckBox_sound', st.voice);
    };
    syncChecks();

    ui.click('CheckBox_music', () => {
        setAudioSettings({ music: !getAudioSettings().music });
        syncChecks();
    });
    ui.click('CheckBox_soundeffect', () => {
        setAudioSettings({ effect: !getAudioSettings().effect });
        syncChecks();
    });
    ui.click('CheckBox_sound', () => {
        const next = !getAudioSettings().voice;
        setAudioSettings({ voice: next });
        syncChecks();
        if (next) playHeroVoice(12516, { debounceMs: 0 });
    });

    const panelAction = ui.el('Panel_action');
    if (panelAction) {
        const box = document.createElement('div');
        box.className = 'hvu';
        box.style.cssText = 'left:74px;bottom:410px;width:572px;padding:18px 20px;border-radius:14px;'
            + 'background:rgba(92,68,42,.10);border:2px solid rgba(112,86,58,.32);'
            + 'display:flex;flex-direction:column;gap:14px;pointer-events:auto;color:#3d2b1f;text-shadow:none;';

        const makeSlider = (label, key) => {
            const row = document.createElement('div');
            row.style.cssText = 'display:flex;align-items:center;gap:12px;font:700 19px/1.2 HVBV-UTM,sans-serif;';
            const lb = document.createElement('span');
            lb.style.cssText = 'width:196px;flex:0 0 auto;white-space:nowrap;color:#4a2f1d;';
            lb.textContent = label;
            const input = document.createElement('input');
            input.type = 'range';
            input.min = '0';
            input.max = '100';
            input.value = String(Math.round((getAudioSettings()[key] || 0) * 100));
            input.style.cssText = 'flex:1;height:10px;accent-color:#d97706;cursor:pointer;';
            const val = document.createElement('span');
            val.style.cssText = 'width:54px;text-align:right;color:#7c2d12;font-weight:800;white-space:nowrap;';
            val.textContent = `${input.value}%`;
            input.oninput = () => {
                val.textContent = `${input.value}%`;
                setAudioSettings({ [key]: Number(input.value) / 100 });
            };
            row.append(lb, input, val);
            return row;
        };

        box.append(
            makeSlider('Âm lượng nhạc nền', 'musicVolume'),
            makeSlider('Âm lượng hiệu ứng', 'effectVolume'),
            makeSlider('Âm lượng ngữ âm', 'voiceVolume'),
        );

        const testRow = document.createElement('div');
        testRow.style.cssText = 'display:flex;gap:10px;justify-content:center;margin-top:8px;';
        const mkBtn = (txt, fn) => {
            const b = document.createElement('button');
            b.type = 'button';
            b.textContent = txt;
            b.style.cssText = 'padding:9px 14px;border-radius:10px;border:2px solid #9a5b13;'
                + 'background:linear-gradient(#ffe680,#f2a922);color:#4a2204;font:800 18px HVBV-UTM,sans-serif;cursor:pointer;white-space:nowrap;';
            b.onclick = (ev) => { ev.stopPropagation(); fn(); };
            return b;
        };
        testRow.append(
            mkBtn('Thử hiệu ứng', () => playRewardSfx()),
            mkBtn('Thử thoại tướng', () => playHeroVoice(12516, { debounceMs: 0 })),
            mkBtn('Thử chiêu thức', () => playSkillCastAudio({ heroId: 31517, actionKind: 'ULTIMATE', isBigMove: true })),
        );
        box.appendChild(testRow);

        const hint = document.createElement('div');
        hint.style.cssText = 'text-align:center;font:600 16px HVBV-UTM,sans-serif;color:#6b5344;margin-top:4px;';
        hint.textContent = 'Nhấp ra ngoài để đóng cài đặt âm thanh';
        box.appendChild(hint);

        panelAction.appendChild(box);
    }
    return ui;
}

// ------------------------------------------------------------------ 6. TỰ ĐỘNG MỞ KHÓA AUTOPLAY & VISIBILITY
function handleUserGesture() {
    unlocked = true;
    const ctx = ensureAudioContext();
    if (ctx && isPaused(ctx)) {
        ctx.resume().then(() => {
            if (settings.music && desiredBgmKey && (!isBgmActuallyPlaying() || bgmNode?.key !== desiredBgmKey || bgmNode?.type !== 'webaudio')) {
                startBgmTrack(desiredBgmKey, ++bgmSeq);
            }
            syncAudioDomTelemetry();
        }).catch(() => {});
    } else if (settings.music && desiredBgmKey && (!isBgmActuallyPlaying() || bgmNode?.key !== desiredBgmKey)) {
        startBgmTrack(desiredBgmKey, ++bgmSeq);
    }
    syncAudioDomTelemetry();
}

if (typeof window !== 'undefined') {
    ['pointerdown', 'pointerup', 'click', 'keydown', 'touchstart'].forEach(evName => {
        window.addEventListener(evName, handleUserGesture, { passive: true, capture: true });
    });

    document.addEventListener('visibilitychange', () => {
        if (document.hidden) {
            bgmNode?.element?.pause();
            if (audioCtx && audioCtx.state === 'running') {
                audioCtx.suspend().catch(() => {});
            } else if (bgmNode?.type === 'html' && bgmNode.audio) {
                try { bgmNode.audio.pause(); } catch { /* ignore */ }
            }
        } else if (unlocked) {
            if (audioCtx && isPaused(audioCtx)) {
                audioCtx.resume().catch(() => {});
            }
            bgmNode?.element?.play().catch(() => {});
            if (settings.music && desiredBgmKey && !isBgmActuallyPlaying()) {
                startBgmTrack(desiredBgmKey, ++bgmSeq);
            }
        }
        syncAudioDomTelemetry();
    });

    window.__hvbvAudio = {
        getState: () => ({
            unlocked,
            audioCtxState: audioCtx?.state || 'uninitialized',
            audioCtxTime: audioCtx?.currentTime || 0,
            settings: getAudioSettings(),
            currentBgmKey,
            desiredBgmKey,
            bgmPlaying: isBgmActuallyPlaying(),
            bgmMode: bgmNode?.type || 'none',
            bgmDuration: bgmNode?.duration || 0,
            bgmStack: [...bgmStack],
            cachedBuffers: bufferCache.size,
            activeSfxCount: activeSfxNodes.size,
            sfxSuccessCount,
            lastDecodeDur,
            lastPlayMode,
            lastPlayErr,
            loadErrors: [...loadErrors],
            manifestLoaded: !!manifest,
            manifestStats: manifest?.stats || null,
        }),
        getHistory: () => [...history],
        clearHistory: () => { history.length = 0; },
        openSettings: () => openAudioSettings(),
        playBgm,
        playUiSfx,
        playHeroVoice,
        playSupportVoice,
        playSkillCastAudio,
        setAudioSettings,
        toggleMuteAll,
    };
}

export const AudioEngine = {
    loadAudioManifest,
    playBgm,
    pushBgm,
    popBgm,
    stopBgm,
    playUiSfx,
    playButtonClick,
    playRewardSfx,
    playLevelUpSfx,
    playBattleResultSfx,
    playHeroVoice,
    playSupportVoice,
    playSkillCastAudio,
    playPerforHitSound,
    ensureSkillAudioLoaded,
    waitForSkillVoiceFinish,
    fadeOutVoice,
    playBattleSynthSfx,
    preloadBattleAudio,
    stopVoice,
    stopCombatAudio,
    getAudioSettings,
    setAudioSettings,
    isMutedAll,
    toggleMuteAll,
    openAudioSettings,
};
