pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// DuckDuckGo web results for the search menu. The html endpoint needs a vqd
// token from the main page first, and throttles bursts, so the script retries
// twice with a short pause before giving up.
Singleton {
    id: root

    property string query: ""
    property bool loading: false
    property string error: ""
    property string raw: ""
    // [{ title, url, snippet, domain }]
    property var results: []

    // Best effort parse of the html endpoint; keep in sync with `script`.
    readonly property string script: [
        "ua=\"Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36\"",
        "i=0",
        "while [ \"$i\" -lt 3 ]; do",
        "  i=$((i + 1))",
        "  jar=\"$(mktemp)\"",
        "  home=\"$(curl -fsS --max-time 10 -A \"$ua\" -c \"$jar\" --get --data-urlencode \"q=$1\" \"https://duckduckgo.com/?ia=web\")\" || { rm -f \"$jar\"; continue; }",
        "  vqd=\"$(printf '%s' \"$home\" | grep -o 'vqd=\"[0-9A-Za-z-]*\"' | head -1 | cut -d'\"' -f2)\"",
        "  page=\"$(curl -fsS --max-time 10 -A \"$ua\" -b \"$jar\" -e \"https://duckduckgo.com/\" -H \"Accept-Language: ru,en;q=0.8\" --get --data-urlencode \"q=$1\" --data-urlencode \"vqd=$vqd\" \"https://html.duckduckgo.com/html/\")\" || { rm -f \"$jar\"; continue; }",
        "  rm -f \"$jar\"",
        "  case \"$page\" in *result__a*) printf '%s' \"$page\"; exit 0 ;; esac",
        "  [ \"$i\" -lt 3 ] && sleep 2.5",
        "done",
        "exit 1"
    ].join("\n")

    function start(screen: string, query: string): void {
        if (root.loading)
            return;
        const q = query.trim().replace(/\s+/g, " ").slice(0, 300);
        if (q === "")
            return;
        root.query = q;
        root.loading = true;
        root.error = "";
        root.results = [];
        root.raw = "";
        Panels.openSearch(screen, "web");
        searchProc.command = ["sh", "-c", root.script, "sh", q];
        searchProc.running = true;
    }

    function decode(text: string): string {
        return text
            .replace(/&#x([0-9a-f]+);/gi, (_, hex) => String.fromCharCode(parseInt(hex, 16)))
            .replace(/&#(\d+);/g, (_, dec) => String.fromCharCode(parseInt(dec, 10)))
            .replace(/&quot;/g, "\"")
            .replace(/&apos;/g, "'")
            .replace(/&lt;/g, "<")
            .replace(/&gt;/g, ">")
            .replace(/&nbsp;/g, " ")
            .replace(/&amp;/g, "&");
    }

    function clean(html: string): string {
        return root.decode(html.replace(/<[^>]*>/g, ""))
            .replace(/\s+/g, " ").trim();
    }

    // DDG links look like //duckduckgo.com/l/?uddg=<encoded url>&rut=…
    function target(href: string): string {
        const match = /[?&]uddg=([^&]+)/.exec(href);
        let url = href;
        if (match) {
            try {
                url = decodeURIComponent(match[1]);
            } catch (e) {
                return "";
            }
        } else if (url.indexOf("//") === 0) {
            url = "https:" + url;
        }
        return /^https?:\/\//.test(url) ? url : "";
    }

    function parse(html: string): void {
        const out = [];
        const blocks = html.split("<div class=\"result results_links");
        for (let i = 1; i < blocks.length && out.length < 8; i++) {
            const block = blocks[i];
            const anchor = /<a[^>]*class="result__a"[^>]*>([\s\S]*?)<\/a>/.exec(block);
            if (!anchor)
                continue;
            const href = /href="([^"]*)"/.exec(anchor[0]);
            const url = href ? root.target(root.decode(href[1])) : "";
            if (url === "")
                continue;
            const snippet = /<a[^>]*class="result__snippet"[^>]*>([\s\S]*?)<\/a>/.exec(block);
            const host = /^https?:\/\/([^\/]+)/.exec(url);
            out.push({
                title: root.clean(anchor[1]),
                url: url,
                snippet: snippet ? root.clean(snippet[1]) : "",
                domain: host ? host[1].replace(/^www\./, "") : ""
            });
        }
        root.results = out;
        if (out.length === 0)
            root.error = "duckduckgo просит подождать — попробуй ещё раз";
    }

    Process {
        id: searchProc

        stdout: StdioCollector {
            onStreamFinished: root.raw = text
        }

        onExited: exitCode => {
            root.loading = false;
            if (exitCode !== 0) {
                root.error = "duckduckgo не ответил — попробуй ещё раз";
                return;
            }
            root.parse(root.raw);
        }
    }
}
