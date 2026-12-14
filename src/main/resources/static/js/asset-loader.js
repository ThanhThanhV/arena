export class AssetLoader {
    constructor() {
        this.manifest = { heroes: {}, avatars: {}, sprites: {}, spriteSheets: {}, idleSheets: {}, actionSheets: {}, vfx: {}, skillCutins: {}, backgrounds: {} };
        this.heroImages = new Map();
        this.heroAvatars = new Map();
        this.heroSprites = new Map();
        this.heroSheets = new Map();
        this.heroIdleSheets = new Map();
        this.heroActionSheets = new Map();
        this.vfxImages = new Map();
        this.skillCutinImages = new Map();
        this.bgImages = new Map();
    }

    async init() {
        try {
            const res = await fetch('/assets/assets-manifest.json?v=hvbv144', { cache: 'no-cache' });
            if (res.ok) {
                this.manifest = await res.json();
            }
        } catch {
            // Fall back silently to procedural Canvas graphics
        }

        const loads = [];
        for (const [key, url] of Object.entries(this.manifest.heroes || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.heroImages.set(key, img);
            }));
        }
        for (const [key, url] of Object.entries(this.manifest.avatars || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.heroAvatars.set(key, img);
            }));
        }
        for (const [key, url] of Object.entries(this.manifest.sprites || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.heroSprites.set(key, img);
            }));
        }
        for (const [key, url] of Object.entries(this.manifest.spriteSheets || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.heroSheets.set(key, img);
            }));
        }
        for (const [key, url] of Object.entries(this.manifest.idleSheets || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.heroIdleSheets.set(key, img);
            }));
        }
        for (const [key, url] of Object.entries(this.manifest.vfx || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.vfxImages.set(key, img);
            }));
        }
        for (const [key, url] of Object.entries(this.manifest.skillCutins || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.skillCutinImages.set(key, img);
            }));
        }
        for (const [heroKey, actions] of Object.entries(this.manifest.actionSheets || {})) {
            if (!actions || typeof actions !== 'object') continue;
            const actionMap = new Map();
            this.heroActionSheets.set(heroKey, actionMap);
            for (const [actType, url] of Object.entries(actions)) {
                loads.push(this._tryLoad(url).then((img) => {
                    if (img) actionMap.set(actType, img);
                }));
            }
        }
        for (const [key, url] of Object.entries(this.manifest.backgrounds || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.bgImages.set(key, img);
            }));
        }
        await Promise.allSettled(loads);
    }

    _tryLoad(url) {
        return new Promise((resolve) => {
            const img = new Image();
            img.onload = () => resolve(img);
            img.onerror = () => resolve(null);
            img.src = url;
        });
    }

    getHeroImage(key) {
        return this.heroImages.get(key) || null;
    }

    getHeroAvatar(key) {
        return this.heroAvatars.get(key) || this.heroImages.get(key) || null;
    }

    getHeroSprite(key) {
        return this.heroSprites.get(key) || null;
    }

    getHeroAttackSprite(key) {
        return this.getHeroSprite(key);
    }

    getHeroSheet(key) {
        return this.heroSheets.get(key) || null;
    }

    getHeroIdleSheet(key) {
        return this.heroIdleSheets.get(key) || null;
    }

    getVfxImage(key) {
        return this.vfxImages.get(key) || null;
    }

    getSkillCutinImage(key) {
        return this.skillCutinImages.get(key) || null;
    }

    getHeroActionSheet(key, actionType) {
        const m = this.heroActionSheets.get(key);
        return m ? (m.get(actionType) || null) : null;
    }

    getBackgroundImage(key) {
        return this.bgImages.get(key) || null;
    }
}
