export class AssetLoader {
    constructor() {
        this.manifest = { heroes: {}, backgrounds: {} };
        this.heroImages = new Map();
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

    getBackgroundImage(key) {
        return this.bgImages.get(key) || null;
    }
}
