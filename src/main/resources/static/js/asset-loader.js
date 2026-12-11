export class AssetLoader {
    constructor() {
        this.manifest = { heroes: {}, sprites: {}, spriteSheets: {}, vfx: {}, backgrounds: {} };
        this.heroImages = new Map();
        this.heroSprites = new Map();
        this.heroSheets = new Map();
        this.vfxImages = new Map();
        this.bgImages = new Map();
    }

    async init() {
        try {
            const res = await fetch('/assets/assets-manifest.json');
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
        for (const [key, url] of Object.entries(this.manifest.vfx || {})) {
            loads.push(this._tryLoad(url).then((img) => {
                if (img) this.vfxImages.set(key, img);
            }));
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

    getHeroSprite(key) {
        return this.heroSprites.get(key) || null;
    }

    getHeroAttackSprite(key) {
        return this.getHeroSprite(key);
    }

    getHeroSheet(key) {
        return this.heroSheets.get(key) || null;
    }

    getVfxImage(key) {
        return this.vfxImages.get(key) || null;
    }

    getBackgroundImage(key) {
        return this.bgImages.get(key) || null;
    }
}
