async function requestJson(url, options = {}) {
    const res = await fetch(url, {
        headers: { 'Content-Type': 'application/json', ...(options.headers || {}) },
        ...options
    });
    const text = await res.text();
    const data = text ? JSON.parse(text) : null;
    if (!res.ok) {
        const msg = data?.message || `Lỗi máy chủ (${res.status})`;
        throw new Error(msg);
    }
    return data;
}

export const GameApi = {
    getState: () => requestJson('/api/state'),
    claimAfk: () => requestJson('/api/afk/claim', { method: 'POST' }),
    quickBattle: () => requestJson('/api/afk/quick-battle', { method: 'POST' }),
    levelUpHero: (id, times = 1) => requestJson(`/api/heroes/${id}/level-up?times=${times}`, { method: 'POST' }),
    breakthroughHero: (id) => requestJson(`/api/heroes/${id}/breakthrough`, { method: 'POST' }),
    resetHero: (id) => requestJson(`/api/heroes/${id}/reset`, { method: 'POST' }),
    starUpHero: (id, fodderHeroId = null) => {
        const q = fodderHeroId ? `?fodderHeroId=${fodderHeroId}` : '';
        return requestJson(`/api/heroes/${id}/star-up${q}`, { method: 'POST' });
    },
    dismantleHero: (id) => requestJson(`/api/heroes/${id}/dismantle`, { method: 'POST' }),
    buyShards: (id) => requestJson(`/api/heroes/${id}/buy-shards`, { method: 'POST' }),
    equipGear: (equipmentId, heroId) => requestJson(`/api/equipment/${equipmentId}/equip?heroId=${heroId}`, { method: 'POST' }),
    unequipGear: (equipmentId) => requestJson(`/api/equipment/${equipmentId}/unequip`, { method: 'POST' }),
    enhanceGear: (equipmentId, times = 1) => requestJson(`/api/equipment/${equipmentId}/enhance?times=${times}`, { method: 'POST' }),
    forgeGear: (equipmentId) => requestJson(`/api/equipment/${equipmentId}/forge`, { method: 'POST' }),
    unlockArtifact: (code) => requestJson(`/api/artifacts/${code}/unlock`, { method: 'POST' }),
    equipArtifact: (code) => requestJson(`/api/artifacts/${code}/equip`, { method: 'POST' }),
    upgradeArtifact: (code) => requestJson(`/api/artifacts/${code}/upgrade`, { method: 'POST' }),
    updateFormation: (payload) => requestJson('/api/formation', {
        method: 'PUT',
        body: JSON.stringify(payload)
    }),
    summon: (count = 1) => requestJson(`/api/summon?count=${count}`, { method: 'POST' }),
    battleStage: (stageNumber) => requestJson(`/api/campaign/battle/${stageNumber}`, { method: 'POST' })
};
