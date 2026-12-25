import QtQuick

// Palette maths and the two hand-built fallback palettes. Kept free of
// Quickshell imports so qmltestrunner can load it without the shell plugin
// (tests/tst_theme.qml) — the day/night contrast has broken twice before.
QtObject {
    id: root

    readonly property var fallbackNight: ({
        deepest: "#0b1a2b",
        bg: "#10243a",
        surface: "#17324d",
        raised: "#1f4263",
        outline: "#2f6a8f",
        ink: "#0a1220",
        text: "#e6f5ff",
        muted: "#8fb3c8",
        disabled: "#51708a",
        aqua: "#3fd0d4",
        mint: "#7ff0c8",
        pink: "#ff8fb8",
        coral: "#ff7a6b",
        orange: "#ffa63d",
        lemon: "#ffe27a",
        lilac: "#9b8cff",
        error: "#ff5f6d",
        shadow: "#060d18"
    })

    readonly property var fallbackDay: ({
        deepest: "#c9e8e4",
        bg: "#e4f6f3",
        surface: "#fdf5e4",
        raised: "#fffaf0",
        outline: "#2b4a63",
        ink: "#1d3347",
        text: "#1d3347",
        muted: "#547186",
        disabled: "#8aa6b5",
        aqua: "#2ba8c4",
        mint: "#4fc9a8",
        pink: "#ff6fa5",
        coral: "#ef6a5a",
        orange: "#f29a2e",
        lemon: "#e7b93f",
        lilac: "#7b6fe0",
        error: "#d94a58",
        shadow: "#6a8a94"
    })

    // Every role buildPalette() produces. Both hand-built fallbacks must cover
    // all of them: a missing key there silently reads as an undefined colour.
    readonly property var paletteRoles: [
        "deepest", "bg", "surface", "raised", "outline", "ink", "text", "muted",
        "disabled", "aqua", "mint", "pink", "coral", "orange", "lemon", "lilac",
        "error", "shadow"
    ]

    function missingRoles(palette: var): var {
        return root.paletteRoles.filter(role => palette[role] === undefined);
    }

    // "#rrggbb" / "#aarrggbb" -> [r, g, b] in 0..1. Garbage reads as black.
    function parseHex(value: string): var {
        let h = String(value).replace("#", "");
        if (h.length === 8)
            h = h.slice(2);
        const out = [0, 0, 0];
        for (let i = 0; i < 3; i++) {
            const v = parseInt(h.slice(i * 2, i * 2 + 2), 16);
            out[i] = isNaN(v) ? 0 : v / 255;
        }
        return out;
    }

    function hex2(v: real): string {
        const n = Math.max(0, Math.min(255, Math.round(v * 255)));
        const s = n.toString(16);
        return s.length < 2 ? "0" + s : s;
    }

    // Mixes `b` into `a` by t (0..1), both hex strings.
    function blend(a: string, b: string, t: real): string {
        const x = root.parseHex(a);
        const y = root.parseHex(b);
        return "#" + root.hex2(x[0] + (y[0] - x[0]) * t)
            + root.hex2(x[1] + (y[1] - x[1]) * t)
            + root.hex2(x[2] + (y[2] - x[2]) * t);
    }

    // Relative luminance of a hex color, 0..1.
    function luma(value: string): real {
        const c = root.parseHex(value);
        const ch = (v) => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2]);
    }

    // WCAG contrast ratio of two hex colours, 1..21.
    function contrast(a: string, b: string): real {
        const x = root.luma(a);
        const y = root.luma(b);
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
    }

    // Keeps a palette role only while it stays legible on `against` (M3
    // containers are pale in light schemes and deep in dark ones, so the same
    // role is not always the readable pick). Falls back to the sibling role.
    function readable(candidate: string, against: string, sibling: string): string {
        return root.contrast(candidate, against) >= 3 ? candidate : sibling;
    }

    // Material 3 roles -> mew.aqua roles. One accent (primary) for anything
    // you can act on, tertiary for the current selection and time, error for
    // danger. Everything else is a neutral surface.
    function buildPalette(fallback: var, m: var, dark: bool): var {
        if (!m || m.primary === undefined || m.surface === undefined)
            return fallback;
        // Day theme reads as paper: plates go white, the header strip keeps a
        // whisper of the wallpaper tint so the header still shows.
        const surface = dark
            ? m.surface_container
            : root.blend(m.surface_container_lowest, m.surface_variant, 0.16);
        const raised = dark
            ? m.surface_container_high
            : root.blend(m.surface_container_lowest, m.surface_variant, 0.45);
        // muted carries 10px labels, not body text: it has to clear 4.5:1 on
        // both plate steps, or it drops to the text colour.
        const muted = root.contrast(m.on_surface_variant, surface) >= 4.5
            && root.contrast(m.on_surface_variant, raised) >= 4.5
            ? m.on_surface_variant : m.on_surface;
        return {
            deepest: m.surface_container_lowest,
            bg: m.surface,
            surface: surface,
            raised: raised,
            // outline_variant alone nearly vanishes on paper; lean it toward
            // the text color so the 2px frames stay frames.
            outline: root.blend(m.outline_variant, m.on_surface, 0.42),
            ink: m.on_primary,                                  // text on accent fills
            text: m.on_surface,
            muted: muted,
            disabled: root.blend(m.on_surface_variant, m.surface, 0.45),
            aqua: m.primary,
            mint: m.secondary,
            pink: root.readable(m.tertiary_container, m.surface_container_low, m.tertiary),
            coral: m.error,
            orange: root.blend(m.tertiary, m.error, 0.35),      // warn
            lemon: m.tertiary,
            lilac: m.secondary_container,
            error: m.error,
            // A hard offset shadow only reads as a shadow when it is darker
            // than the plate. M3's lowest surface is white in light schemes,
            // so there the shadow is mixed out of the text colour instead.
            shadow: dark ? m.surface_container_lowest
                : root.blend(m.on_surface, m.surface_container, 0.22)
        };
    }
}
