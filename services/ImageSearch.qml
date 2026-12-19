pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

// Reverse image search, menu only. DuckDuckGo has no reverse image search, so
// the crop goes to catbox and then through Yandex's image search; a result
// opens in the browser only when clicked.
Singleton {
    id: root

    property bool loading: false
    property string error: ""
    property string raw: ""
    // [{ title, url, domain, thumb }]
    property var results: []

    // One script: upload the crop, then fetch the Yandex imageview page.
    readonly property string script: [
        "ua=\"Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36\"",
        "url=$(curl -fsS --max-time 20 -A \"$ua\" -F \"reqtype=fileupload\" -F \"fileToUpload=@$1\" \"https://catbox.moe/user/api.php\") || exit 1",
        "case \"$url\" in https://*) ;; *) exit 1 ;; esac",
        "curl -fsS -L --max-time 25 -A \"$ua\" -H \"Accept-Language: ru,en;q=0.8\" --get --data-urlencode \"rpt=imageview\" --data-urlencode \"url=$url\" \"https://yandex.ru/images/search\""
    ].join("\n")

    function start(screen: string, cropPath: string): void {
        if (root.loading || cropPath === "")
            return;
        root.loading = true;
        root.error = "";
        root.results = [];
        root.raw = "";
        Panels.openSearch(screen, "images");
        fetchProc.command = ["sh", "-c", root.script, "sh", cropPath];
        fetchProc.running = true;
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

    function parse(html: string): void {
        const out = [];
        const blocks = html.split("<li class=\"CbirSites-Item\">");
        for (let i = 1; i < blocks.length && out.length < 8; i++) {
            const block = blocks[i];
            const title = /class="CbirSites-ItemTitle"><a href="([^"]*)"[^>]*>([\s\S]*?)<\/a>/.exec(block);
            if (!title)
                continue;
            const url = root.decode(title[1]);
            const host = /^https?:\/\/([^\/]+)/.exec(url);
            const img = /<img[^>]*src="([^"]*)"/.exec(block);
            out.push({
                title: root.clean(title[2]),
                url: url,
                domain: host ? host[1].replace(/^www\./, "") : "",
                thumb: img ? "https:" + root.decode(img[1]) : ""
            });
        }
        root.results = out;
        if (out.length === 0)
            root.error = "ничего похожего не нашлось";
    }

    Process {
        id: fetchProc

        stdout: StdioCollector {
            onStreamFinished: root.raw = text
        }

        onExited: exitCode => {
            root.loading = false;
            if (exitCode !== 0) {
                root.error = "не смог загрузить картинку";
                return;
            }
            root.parse(root.raw);
        }
    }
}
