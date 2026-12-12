import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { chromium } from 'playwright';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const templatePath = path.join(root, 'src/main/resources/templates/index.html');
const staticDir = path.join(root, 'src/main/resources/static');
const appScriptPath = path.join(staticDir, 'js/app.js');
const battleScriptPath = path.join(staticDir, 'js/battle-canvas.js');
const fixturePath = path.join(root, '.ui-visual-smoke.html');

let html = await fs.readFile(templatePath, 'utf8');
const appSource = await fs.readFile(appScriptPath, 'utf8');
const accessibilityStart = appSource.indexOf('function visibleModalBackdrops()');
const accessibilityEnd = appSource.indexOf('function bindEvents()', accessibilityStart);
assert.ok(accessibilityStart >= 0 && accessibilityEnd > accessibilityStart,
    'Modal accessibility functions must remain available in app.js');
const accessibilitySource = appSource.slice(accessibilityStart, accessibilityEnd);
html = html.replace(/th:href="@\{\/([^}]+)\}"/g, (_, asset) => {
    return `href="${pathToFileURL(path.join(staticDir, asset)).href}"`;
});
html = html.replace(/<script[^>]*th:src="@\{\/js\/app\.js\}"[^>]*><\/script>/, '');
await fs.writeFile(fixturePath, html, 'utf8');

const browser = await chromium.launch({ headless: true, args: ['--allow-file-access-from-files'] });
const page = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1 });
const widths = [360, 390, 430, 600, 768, 899, 900, 1024, 1280, 1440, 1920];
const failures = [];

try {
    await page.goto(pathToFileURL(fixturePath).href, { waitUntil: 'load' });
    await page.addStyleTag({ content: '*, *::before, *::after { animation: none !important; transition: none !important; }' });
    await page.evaluate(() => document.fonts.ready);

    for (const width of widths) {
        await page.setViewportSize({ width, height: 900 });
        const result = await page.evaluate(() => {
            const shell = document.querySelector('.phone-shell');
            const main = document.querySelector('.main-viewport');
            const sidebar = document.querySelector('.desktop-sidebar');
            const bottomNav = document.querySelector('.bottom-nav');
            return {
                viewport: window.innerWidth,
                documentWidth: document.documentElement.scrollWidth,
                bodyWidth: document.body.scrollWidth,
                shellWidth: Math.round(shell.getBoundingClientRect().width),
                mainWidth: Math.round(main.getBoundingClientRect().width),
                sidebarDisplay: getComputedStyle(sidebar).display,
                bottomNavDisplay: getComputedStyle(bottomNav).display
            };
        });

        if (result.documentWidth > width + 1 || result.bodyWidth > width + 1) {
            failures.push(`Horizontal overflow at ${width}px: ${JSON.stringify(result)}`);
        }
        if (width < 900 && result.bottomNavDisplay === 'none') {
            failures.push(`Mobile/tablet bottom navigation hidden at ${width}px`);
        }
        if (width >= 900 && result.sidebarDisplay === 'none') {
            failures.push(`Desktop sidebar hidden at ${width}px`);
        }
    }

    // Exercise the production battle renderer's speed and skip lifecycle on a real browser canvas.
    await page.evaluate(async (moduleUrl) => {
        const module = await import(moduleUrl);
        window.BattleCanvasRenderer = module.BattleCanvasRenderer;
    }, pathToFileURL(battleScriptPath).href);
    const battleSmoke = await page.evaluate(() => {
        const canvas = document.createElement('canvas');
        canvas.width = 480;
        canvas.height = 600;
        document.body.appendChild(canvas);
        let completed = 0;
        const renderer = new window.BattleCanvasRenderer(
            canvas,
            { getBackgroundImage: () => null },
            { onComplete: () => { completed += 1; } }
        );
        renderer.playReport({ events: [], initialUnits: [], backgroundKey: null });
        renderer.setSpeed(3);
        renderer.skipToEnd();
        const result = {
            speed: renderer.speedMultiplier,
            finished: renderer.finished,
            completed
        };
        renderer.stop();
        canvas.remove();
        return result;
    });
    if (battleSmoke.speed !== 3 || !battleSmoke.finished || battleSmoke.completed !== 1) {
        failures.push(`Battle speed/skip lifecycle failed: ${JSON.stringify(battleSmoke)}`);
    }

    // Exercise the production modal focus/scroll lifecycle without booting game APIs.
    await page.addScriptTag({ content: accessibilitySource });
    await page.evaluate(() => initializeModalAccessibility());
    await page.locator('#btnOpenInventory').focus();
    await page.evaluate(() => { document.getElementById('inventoryModal').style.display = 'flex'; });
    await page.waitForFunction(() => {
        const modal = document.getElementById('inventoryModal');
        return modal.contains(document.activeElement) && document.body.style.overflow === 'hidden';
    });

    const parentFocus = await page.evaluate(() => {
        const modal = document.getElementById('inventoryModal');
        const focusables = [...modal.querySelectorAll(
            'a[href], button:not([disabled]), input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
        )].filter(el => el.getClientRects().length > 0);
        focusables[0].dataset.smokeFocus = 'first';
        focusables.at(-1).dataset.smokeFocus = 'last';
        focusables.at(-1).focus();
    });
    await page.keyboard.press('Tab');
    await page.waitForFunction(() => document.activeElement?.dataset.smokeFocus === 'first');
    await page.keyboard.press('Shift+Tab');
    await page.waitForFunction(() => document.activeElement?.dataset.smokeFocus === 'last');

    await page.evaluate(() => { document.getElementById('itemSelectModal').style.display = 'flex'; });
    await page.waitForFunction(() => {
        const parent = document.getElementById('inventoryModal');
        const nested = document.getElementById('itemSelectModal');
        return nested.contains(document.activeElement)
            && parent.hasAttribute('inert')
            && parent.getAttribute('aria-hidden') === 'true';
    });
    await page.evaluate(() => { document.getElementById('itemSelectModal').style.display = 'none'; });
    await page.waitForFunction(() => document.activeElement?.dataset.smokeFocus === 'last');
    await page.evaluate(() => { document.getElementById('inventoryModal').style.display = 'none'; });
    await page.waitForFunction(() =>
        document.activeElement?.id === 'btnOpenInventory'
        && document.body.style.overflow !== 'hidden'
    );

    for (const width of [360, 390, 768, 1024, 1440]) {
        await page.setViewportSize({ width, height: 900 });
        const modal = await page.evaluate(() => {
            const backdrop = document.getElementById('inventoryModal');
            backdrop.style.display = 'flex';
            const card = backdrop.querySelector('.modal-card').getBoundingClientRect();
            const layer = getComputedStyle(backdrop).zIndex;
            const nestedLayer = getComputedStyle(document.getElementById('itemSelectModal')).zIndex;
            return {
                top: Math.round(card.top),
                bottom: Math.round(card.bottom),
                width: Math.round(card.width),
                viewportHeight: window.innerHeight,
                viewportWidth: window.innerWidth,
                layer: Number(layer),
                nestedLayer: Number(nestedLayer)
            };
        });
        if (modal.top < -1 || modal.bottom > 901 || modal.width > width + 1) {
            failures.push(`Inventory modal escapes viewport at ${width}px: ${JSON.stringify(modal)}`);
        }
        if (modal.nestedLayer <= modal.layer) {
            failures.push(`Nested picker layer is not above modal at ${width}px: ${JSON.stringify(modal)}`);
        }
        await page.evaluate(() => { document.getElementById('inventoryModal').style.display = 'none'; });
    }

    await page.setViewportSize({ width: 390, height: 844 });
    const foundation = await page.evaluate(() => {
        const triggerButtons = [...document.querySelectorAll('[data-trigger]')];
        const missingTargets = triggerButtons
            .map(button => button.dataset.trigger)
            .filter(id => !document.getElementById(id));
        const ids = [...document.querySelectorAll('[id]')].map(el => el.id);
        const duplicateIds = ids.filter((id, index) => ids.indexOf(id) !== index);
        const dialogCards = [...document.querySelectorAll('.modal-card[role="dialog"]')];
        const unnamedDialogs = dialogCards.filter(card =>
            !card.getAttribute('aria-label') && !card.getAttribute('aria-labelledby')
        );
        const navTargets = [...document.querySelectorAll('[data-nav]')]
            .map(button => button.dataset.nav)
            .filter(tab => !document.getElementById('tab-' + tab));
        const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
        return {
            missingTargets, duplicateIds, unnamedDialogs: unnamedDialogs.length, navTargets,
            dialogCount: dialogCards.length,
            touchTargets: [...document.querySelectorAll('.bottom-nav .nav-btn')]
                .map(el => Math.min(el.getBoundingClientRect().width, el.getBoundingClientRect().height))
        };
    });
    if (foundation.missingTargets.length) failures.push(`Missing data-trigger targets: ${foundation.missingTargets.join(', ')}`);
    if (foundation.duplicateIds.length) failures.push(`Duplicate HTML IDs: ${foundation.duplicateIds.join(', ')}`);
    if (foundation.unnamedDialogs) failures.push(`${foundation.unnamedDialogs} modal dialogs have no accessible name`);
    if (foundation.navTargets.length) failures.push(`Missing navigation panels: ${foundation.navTargets.join(', ')}`);
    if (foundation.touchTargets.some(size => size < 40)) failures.push('Bottom navigation has a touch target below 40px');

    const battleControlIds = [
        'btnSpeedToggle', 'btnSkipBattle', 'btnToggleBattleLog',
        'btnBackToStages', 'btnRetryStage', 'btnNextStage'
    ];
    const missingBattleBindings = battleControlIds.filter(id =>
        !html.includes(`id="${id}"`) || !appSource.includes(`getElementById('${id}').addEventListener`)
    );
    if (missingBattleBindings.length) {
        failures.push(`Battle controls without a wired handler: ${missingBattleBindings.join(', ')}`);
    }
    for (const mode of ['campaign', 'tower', 'faction', 'dungeon', 'boss', 'arena', 'guild_boss']) {
        if (!appSource.includes(`mode === '${mode}'`)) failures.push(`Battle result flow missing mode: ${mode}`);
    }
    if (!appSource.includes('battleRenderer.setSpeed(state.speedMultiplier)')
        || !appSource.includes('battleRenderer?.skipToEnd()')
        || !appSource.includes('runNextStageOrFloor(state.battleContext, state.lastReport)')) {
        failures.push('Battle speed, skip or next-stage dispatch is not wired to the renderer');
    }

    await page.keyboard.press('Tab');
    const keyboardFocusVisible = await page.evaluate(() => {
        const active = document.activeElement;
        return active instanceof HTMLElement
            && active.matches(':focus-visible')
            && parseFloat(getComputedStyle(active).outlineWidth) >= 2;
    });
    if (!keyboardFocusVisible) failures.push('Keyboard navigation does not expose a visible focus outline');

    const contrast = await page.evaluate(() => {
        const styles = getComputedStyle(document.documentElement);
        const hex = name => styles.getPropertyValue(name).trim();
        const toLuminance = value => {
            const match = value.match(/^#([0-9a-f]{6})$/i);
            if (!match) return null;
            const rgb = [0, 2, 4].map(offset => parseInt(match[1].slice(offset, offset + 2), 16) / 255);
            const channels = rgb.map(channel => channel <= .04045 ? channel / 12.92 : ((channel + .055) / 1.055) ** 2.4);
            return channels[0] * .2126 + channels[1] * .7152 + channels[2] * .0722;
        };
        const surface = toLuminance(hex('--color-card'));
        return ['--color-text', '--color-text-muted', '--color-gold-light', '--color-blue', '--color-success', '--color-danger']
            .map(token => {
                const foreground = toLuminance(hex(token));
                const ratio = foreground == null || surface == null ? 0
                    : (Math.max(foreground, surface) + .05) / (Math.min(foreground, surface) + .05);
                return { token, ratio };
            });
    });
    for (const item of contrast) {
        if (item.ratio < 4.5) failures.push(`Text contrast below WCAG AA for ${item.token}: ${item.ratio.toFixed(2)}:1`);
    }

    await page.emulateMedia({ reducedMotion: 'reduce' });
    const motion = await page.evaluate(() => ({
        panelAnimation: getComputedStyle(document.querySelector('.tab-panel')).animationDuration,
        modalAnimation: getComputedStyle(document.querySelector('#inventoryModal .modal-card')).animationDuration
    }));
    if (parseFloat(motion.panelAnimation) > 0.001 || parseFloat(motion.modalAnimation) > 0.001) {
        failures.push(`Reduced motion not respected: ${JSON.stringify(motion)}`);
    }
    await page.emulateMedia({ reducedMotion: 'no-preference' });

    assert.deepEqual(failures, [], failures.join('\\n'));
    console.log(`Responsive visual smoke PASS: ${widths.length} viewport widths + 5 modal geometry checks + battle speed/skip lifecycle + modal focus lifecycle + battle control wiring + keyboard/reduced-motion/contrast checks (${foundation.dialogCount} dialogs).`);
} finally {
    await browser.close();
    await fs.rm(fixturePath, { force: true });
}
