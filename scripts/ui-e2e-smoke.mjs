import assert from 'node:assert/strict';
import { chromium } from 'playwright';

const baseUrl = process.env.ARENA_BASE_URL || 'http://127.0.0.1:8080';
const browser = await chromium.launch({ headless: true });
const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
page.setDefaultTimeout(30_000);

const pageErrors = [];
page.on('pageerror', error => pageErrors.push(error.message));

try {
    await page.goto(baseUrl, { waitUntil: 'domcontentloaded' });
    await page.waitForFunction(() => document.querySelectorAll('#heroGrid .hero-card').length > 0, null, { timeout: 60_000 });

    // Mobile navigation, hero detail, and formation persistence.
    await page.locator('.bottom-nav [data-nav="heroes"]').click();
    await page.locator('#heroGrid .hero-card').first().click();
    await page.waitForFunction(() => document.getElementById('heroModal')?.style.display === 'flex');
    await page.locator('#btnCloseHeroModal').click();
    await page.waitForFunction(() => document.getElementById('heroModal')?.style.display === 'none');

    await page.locator('.bottom-nav [data-nav="formation"]').click();
    await page.locator('#btnSaveFormation').click();
    await page.waitForFunction(() => [...document.querySelectorAll('.toast')].some(el => el.textContent.includes('Đã lưu đội hình')));

    // Inventory entry point and modal close lifecycle.
    await page.locator('.bottom-nav [data-nav="lobby"]').click();
    await page.locator('#btnOpenInventory').click();
    await page.waitForFunction(() => document.getElementById('inventoryModal')?.style.display === 'flex');
    await page.locator('#btnCloseInventoryModal').click();
    await page.waitForFunction(() => document.getElementById('inventoryModal')?.style.display === 'none');

    // Verify every remaining economy/social/account entry point opens and closes.
    for (const [triggerId, modalId] of [
        ['btnOpenQuests', 'questModal'],
        ['btnOpenShop', 'shopModal'],
        ['btnOpenPvp', 'pvpModal'],
        ['btnOpenGuild', 'guildModal'],
        ['btnOpenWelfare', 'welfareModal'],
        ['btnOpenAccount', 'accountModal']
    ]) {
        await page.locator(`#${triggerId}`).click();
        await page.waitForFunction(id => document.getElementById(id)?.style.display === 'flex', modalId);
        await page.keyboard.press('Escape');
        await page.waitForFunction(id => document.getElementById(id)?.style.display === 'none', modalId);
    }

    // Register, logout, and login again while preserving the guest session progress.
    const testUsername = `arena_e2e_${Date.now()}`;
    const testPassword = 'ArenaE2E2026!';
    await page.locator('#btnOpenAccount').click();
    await page.waitForFunction(() => document.getElementById('accountModal')?.style.display === 'flex');
    await page.locator('#btnTabAccRegister').click();
    await page.locator('#inpAuthUsername').fill(testUsername);
    await page.locator('#inpAuthDisplayName').fill('Arena E2E');
    await page.locator('#inpAuthPassword').fill(testPassword);
    await page.locator('#chkKeepGuest').check();
    await page.locator('#btnSubmitAuth').click();
    await page.waitForFunction(username =>
        document.getElementById('accountModal')?.style.display === 'none'
        && document.getElementById('topAccountLabel')?.textContent === username,
    testUsername);

    await page.locator('#btnOpenAccount').click();
    await page.waitForFunction(() => document.getElementById('btnDoLogout') !== null);
    await page.locator('#btnDoLogout').click();
    await page.waitForFunction(() =>
        document.getElementById('topAccountLabel')?.textContent === 'Khách'
        && document.getElementById('btnTabAccLogin') !== null
    );
    await page.locator('#btnTabAccLogin').click();
    await page.locator('#inpAuthUsername').fill(testUsername);
    await page.locator('#inpAuthPassword').fill(testPassword);
    await page.locator('#btnSubmitAuth').click();
    await page.waitForFunction(username =>
        document.getElementById('accountModal')?.style.display === 'none'
        && document.getElementById('topAccountLabel')?.textContent === username,
    testUsername);

    // Real campaign battle: speed cycle, skip, result, retry and next-stage dispatch.
    const firstBattleResponse = page.waitForResponse(response =>
        response.url().includes('/api/campaign/battle/1') && response.request().method() === 'POST'
    );
    await page.locator('#btnLobbyQuickFight').click();
    await firstBattleResponse;
    await page.waitForFunction(() => document.getElementById('arenaView')?.style.display === 'flex');
    const speed = page.locator('#btnSpeedToggle');
    await speed.click();
    assert.equal((await speed.textContent()).trim(), 'x2');
    await speed.click();
    assert.equal((await speed.textContent()).trim(), 'x3');
    await speed.click();
    assert.equal((await speed.textContent()).trim(), 'x1');

    await page.locator('#btnSkipBattle').click();
    await page.waitForFunction(() => document.getElementById('battleResultModal')?.style.display === 'flex', null, { timeout: 60_000 });
    const firstResult = (await page.locator('#battleResultBody').innerText()).trim();
    assert.match(firstResult, /CHIẾN THẮNG|THẤT BẠI/);

    await page.locator('#btnResultClose').click();
    await page.waitForFunction(() => document.getElementById('battleResultModal')?.style.display === 'none');
    const retryResponse = page.waitForResponse(response =>
        response.url().includes('/api/campaign/battle/1') && response.request().method() === 'POST'
    );
    await page.locator('#btnRetryStage').click();
    await retryResponse;
    await page.waitForFunction(() => document.getElementById('arenaView')?.style.display === 'flex');
    await page.locator('#btnSkipBattle').click();
    await page.waitForFunction(() => document.getElementById('battleResultModal')?.style.display === 'flex', null, { timeout: 60_000 });

    const retryResult = (await page.locator('#battleResultBody').innerText()).trim();
    assert.match(retryResult, /CHIẾN THẮNG|THẤT BẠI/);

    const nextButton = page.locator('#btnResultNext');
    assert.equal(await nextButton.count(), 1, 'Starter squad should unlock the next campaign stage after victory');
    let nextStageExercised = false;
    if (await nextButton.count()) {
        const previousStageTitle = await page.locator('#arenaStageTitle').innerText();
        const nextBattleResponse = page.waitForResponse(response =>
            response.url().includes('/api/campaign/battle/2') && response.request().method() === 'POST'
        );
        await nextButton.click();
        await nextBattleResponse;
        await page.waitForFunction(previousTitle =>
            document.getElementById('arenaStageTitle')?.textContent !== previousTitle,
        previousStageTitle);
        await page.locator('#btnSkipBattle').click();
        await page.waitForFunction(() => document.getElementById('battleResultModal')?.style.display === 'flex', null, { timeout: 60_000 });
        nextStageExercised = true;
    }

    await page.setViewportSize({ width: 844, height: 390 });
    const landscape = await page.evaluate(() => ({
        overflow: document.documentElement.scrollWidth > innerWidth + 1,
        bottomNav: getComputedStyle(document.querySelector('.bottom-nav')).display
    }));
    assert.equal(landscape.overflow, false, 'Mobile landscape must not overflow horizontally');
    assert.notEqual(landscape.bottomNav, 'none', 'Mobile bottom navigation must remain visible in landscape');
    await page.setViewportSize({ width: 390, height: 844 });

    if (await page.locator('#battleResultModal').evaluate(el => el.style.display === 'flex')) {
        await page.locator('#btnResultClose').click();
    }
    await page.locator('#btnBackToStages').click();
    await page.locator('.bottom-nav [data-nav="lobby"]').click();

    // Desktop shell after resizing the same live session.
    await page.setViewportSize({ width: 1280, height: 900 });
    const desktop = await page.evaluate(() => ({
        overflow: document.documentElement.scrollWidth > innerWidth + 1,
        sidebar: getComputedStyle(document.querySelector('.desktop-sidebar')).display
    }));
    assert.equal(desktop.overflow, false, 'Desktop session must not overflow horizontally');
    assert.notEqual(desktop.sidebar, 'none', 'Desktop sidebar must be visible');

    assert.deepEqual(pageErrors, [], pageErrors.join('\\n'));
    assert.equal(nextStageExercised, true, 'Next-stage battle dispatch must be exercised');
    console.log('Live app E2E PASS: boot, mobile navigation, hero detail, formation save, Inventory/Shop/Quest/PvP/Guild/Welfare/Account, register/logout/login, battle speed/skip, result, retry, next stage, mobile landscape, desktop resize.');
} finally {
    await browser.close();
}
