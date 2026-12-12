import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { chromium } from 'playwright';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const templatePath = path.join(root, 'src/main/resources/templates/index.html');
const staticDir = path.join(root, 'src/main/resources/static');
const fixturePath = path.join(root, '.ui-visual-smoke.html');

let html = await fs.readFile(templatePath, 'utf8');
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

    assert.deepEqual(failures, [], failures.join('\n'));
    console.log(`Responsive visual smoke PASS: ${widths.length} viewport widths + 5 modal viewport checks.`);
} finally {
    await browser.close();
    await fs.rm(fixturePath, { force: true });
}
