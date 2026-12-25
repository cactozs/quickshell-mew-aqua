import QtQuick
import QtTest
import "../theme/math"

// Palette maths and the day/night fallbacks. ColorMath has no Quickshell
// imports, so this runs under plain qmltestrunner (see tests/run.sh).
// The light theme's contrast broke twice, so the ratio check is the point.
TestCase {
    name: "Theme"

    ColorMath {
        id: math
    }

    // A stand-in for what matugen writes: the roles buildPalette() reads.
    function sampleMatugen(dark: bool): var {
        return dark ? {
            primary: "#a7cdd8",
            on_primary: "#0d353f",
            secondary: "#bbc9ce",
            secondary_container: "#3e4b4f",
            tertiary: "#d6bee0",
            tertiary_container: "#9f89a9",
            error: "#ffb4ab",
            surface: "#121414",
            surface_variant: "#41484a",
            on_surface: "#e2e2e3",
            on_surface_variant: "#c1c8ca",
            surface_container: "#1e2021",
            surface_container_low: "#1a1c1c",
            surface_container_high: "#282a2b",
            surface_container_lowest: "#0d0e0f",
            outline_variant: "#41484a"
        } : {
            primary: "#3f636e",
            on_primary: "#ffffff",
            secondary: "#4b626a",
            secondary_container: "#cee7f0",
            tertiary: "#63597a",
            tertiary_container: "#e9ddff",
            error: "#ba1a1a",
            surface: "#f5fafc",
            surface_variant: "#dbe4e7",
            on_surface: "#171d1f",
            on_surface_variant: "#3f484b",
            surface_container: "#e9eff1",
            surface_container_low: "#eff5f7",
            surface_container_high: "#e3e9eb",
            surface_container_lowest: "#ffffff",
            outline_variant: "#bfc8cb"
        };
    }

    function contrast(a: string, b: string): real {
        return math.contrast(a, b);
    }

    function test_parseHex() {
        compare(math.parseHex("#ff0000"), [1, 0, 0]);
        compare(math.parseHex("#00ff00"), [0, 1, 0]);
        verify(Math.abs(math.parseHex("#808080")[0] - 0.502) < 0.01);
        compare(math.parseHex("garbage")[0], 0);
        compare(math.parseHex("#800000ff"), [0, 0, 1]);
    }

    function test_blendEndpoints() {
        compare(math.blend("#000000", "#ffffff", 0), "#000000");
        compare(math.blend("#000000", "#ffffff", 1), "#ffffff");
        compare(math.blend("#000000", "#ffffff", 0.5), "#808080");
    }

    function test_lumaOrdersDarkAndLight() {
        verify(math.luma("#000000") < math.luma("#ffffff"));
        verify(math.luma("#101010") < math.luma("#808080"));
        compare(math.luma("#ffffff"), 1);
    }

    function test_fallbacksCoverEveryRole() {
        compare(math.missingRoles(math.fallbackNight), []);
        compare(math.missingRoles(math.fallbackDay), []);
    }

    function test_builtPalettesCoverEveryRole() {
        const night = math.buildPalette(math.fallbackNight, sampleMatugen(true), true);
        const day = math.buildPalette(math.fallbackDay, sampleMatugen(false), false);
        compare(math.missingRoles(night), []);
        compare(math.missingRoles(day), []);
    }

    function test_missingMatugenFallsBack() {
        compare(math.buildPalette(math.fallbackNight, null, true), math.fallbackNight);
        compare(math.buildPalette(math.fallbackDay, {}, false), math.fallbackDay);
    }

    function test_fallbacksStayReadable() {
        for (const palette of [math.fallbackNight, math.fallbackDay]) {
            // Text roles have to clear 3:1 on both the page and the plate.
            for (const [fg, bg] of [["text", "bg"], ["text", "surface"],
                ["muted", "bg"], ["muted", "surface"], ["ink", "aqua"]]) {
                const ratio = contrast(palette[fg], palette[bg]);
                verify(ratio >= 3, fg + " on " + bg + " is only "
                    + ratio.toFixed(2) + ":1");
            }
            // Frames are 2px lines, not text: they only have to stand off the
            // surface enough to read as an edge.
            verify(contrast(palette.outline, palette.bg) >= 1.8,
                "outline on bg is " + contrast(palette.outline, palette.bg).toFixed(2));
            // The accent carries icons and fills, never body text, so 2:1 is
            // the bar; the day fallback's aqua sits at 2.5:1.
            verify(contrast(palette.aqua, palette.bg) >= 2,
                "aqua on bg is " + contrast(palette.aqua, palette.bg).toFixed(2));
        }
    }

    // Same check on what a real wallpaper produces in the light theme, where
    // paper plates and dark ink have to survive pale M3 containers.
    function test_lightPaletteFromWallpaperStaysReadable() {
        const day = math.buildPalette(math.fallbackDay, sampleMatugen(false), false);
        for (const [fg, bg] of [["text", "surface"], ["text", "bg"],
            ["muted", "surface"], ["outline", "surface"], ["ink", "aqua"]]) {
            const ratio = contrast(day[fg], day[bg]);
            verify(ratio >= 3, "day: " + fg + " on " + bg + " is only "
                + ratio.toFixed(2) + ":1");
        }
    }

    // muted carries the 10px labels (hints, meta, group headers): those need
    // 4.5:1, not the 3:1 body-text bar, on the plate and on the hover step.
    function test_mutedClearsMicroTextContrast() {
        for (const palette of [math.fallbackNight, math.fallbackDay]) {
            for (const bg of ["surface", "raised"]) {
                const ratio = contrast(palette.muted, palette[bg]);
                verify(ratio >= 4.5, "muted on " + bg + " is only "
                    + ratio.toFixed(2) + ":1");
            }
        }
    }

    function test_builtPalettesKeepMutedLegible() {
        const night = math.buildPalette(math.fallbackNight, sampleMatugen(true), true);
        const day = math.buildPalette(math.fallbackDay, sampleMatugen(false), false);
        for (const palette of [night, day]) {
            for (const bg of ["surface", "raised"]) {
                const ratio = contrast(palette.muted, palette[bg]);
                verify(ratio >= 4.5, "built muted on " + bg + " is only "
                    + ratio.toFixed(2) + ":1");
            }
        }
    }

    function test_readableFallsBackWhenIllegible() {
        compare(math.readable("#ffffff", "#ffffff", "#111111"), "#111111");
        compare(math.readable("#000000", "#ffffff", "#111111"), "#000000");
    }
}
