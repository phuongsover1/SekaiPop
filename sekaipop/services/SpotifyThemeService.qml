pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

// Themes for the Spotify desktop app (Settings > Desktop > Spotify theme), through Spicetify
// and the themes of github.com/spicetify/spicetify-themes. The work is
// scripts/theming/spotify-theme.sh: its header lists the commands and exit codes.
//
// The themes (and their preview pictures) are cloned into ~/.cache/sekaipop/spotify-themes the
// first time the page is opened with a network; picking one copies it into Spicetify's
// Themes folder and runs `spicetify apply`. Spicetify has to be installed, and Spotify's own
// folder has to be writable by you: `writable` says so, `fixCommand` is the line to run
// yourself (the shell never asks for root).
//
//   qs -c sekaipop ipc call spotifytheme status
//   qs -c sekaipop ipc call spotifytheme set Sleek Nord
//   qs -c sekaipop ipc call spotifytheme revert
Singleton {
    id: root

    readonly property string script: Directories.script("theming/spotify-theme.sh")

    // ===== what is there =====
    property bool known: false
    property bool spicetify: false
    property string spotifyDir: ""
    property bool writable: false
    property bool repoReady: false
    property string currentTheme: ""
    property string currentScheme: ""
    // [{ id, preview (a file path or ""), schemes: [names] }]
    property var themes: []

    // What to run to let Spicetify write to Spotify's folder (shown, never run for you).
    readonly property string fixCommand: root.spotifyDir !== ""
        ? "sudo chmod a+wr -R " + root.spotifyDir : ""

    // ===== what is happening =====
    readonly property bool busy: runner.running || fetcher.running
    property bool fetching: fetcher.running
    // The id being applied, for its tile.
    property string applying: ""
    // The last problem in words ("" when all is well).
    property string note: ""

    readonly property bool ready: root.spicetify && root.writable && root.themes.length > 0

    function themeById(id) {
        for (const t of root.themes) {
            if (t.id === id)
                return t
        }
        return null
    }

    // The scheme to use for a theme: the one in use if it is this theme's, else the first.
    function schemeFor(id) {
        const t = root.themeById(id)
        if (!t || t.schemes.length === 0)
            return ""
        if (id === root.currentTheme && t.schemes.indexOf(root.currentScheme) >= 0)
            return root.currentScheme
        return t.schemes[0]
    }

    // ===== doing =====
    function refresh() {
        if (!statusProc.running)
            statusProc.running = true
    }

    // Get the themes once. Called when the Settings page opens.
    function open() {
        root.refresh()
        if (!root.repoReady && !fetcher.running)
            fetcher.running = true
    }

    function update() {
        if (!fetcher.running)
            fetcher.running = true
    }

    function apply(id, scheme) {
        if (runner.running || !root.ready || !root.themeById(id))
            return
        root.note = ""
        root.applying = id
        const s = scheme !== undefined ? scheme : root.schemeFor(id)
        runner.command = ["sh", root.script, "apply", id, s]
        runner.running = true
    }

    function setScheme(scheme) {
        if (root.currentTheme !== "")
            root.apply(root.currentTheme, scheme)
    }

    function revert() {
        if (runner.running)
            return
        root.note = ""
        root.applying = ""
        runner.command = ["sh", root.script, "revert"]
        runner.running = true
    }

    function describe(code) {
        switch (code) {
        case 2: return "No such theme."
        case 3: return "Spicetify is not installed."
        case 4: return "Spotify's folder is not writable: run  " + root.fixCommand
        case 5: return "Could not get the themes (no network?)."
        default: return "Spicetify failed; run  spicetify apply  in a terminal to see why."
        }
    }

    Process {
        id: statusProc
        command: ["sh", root.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const kv = {}
                for (const line of text.split("\n")) {
                    const i = line.indexOf("=")
                    if (i > 0)
                        kv[line.slice(0, i)] = line.slice(i + 1).trim()
                }
                root.spicetify = kv.spicetify === "yes"
                root.spotifyDir = kv.spotify || ""
                root.writable = kv.writable === "yes"
                root.repoReady = kv.repo === "yes"
                root.currentTheme = kv.theme || ""
                root.currentScheme = kv.scheme || ""
                root.known = true
                if (root.repoReady && root.themes.length === 0)
                    lister.running = true
            }
        }
    }

    Process {
        id: lister
        command: ["sh", root.script, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const line of text.split("\n")) {
                    const p = line.split("|")
                    if (p.length < 3 || p[0] === "")
                        continue
                    out.push({
                        id: p[0],
                        preview: p[1],
                        schemes: p[2] === "" ? [] : p[2].split(",")
                    })
                }
                root.themes = out
            }
        }
    }

    Process {
        id: fetcher
        command: ["sh", root.script, "fetch"]
        onExited: code => {
            if (code !== 0)
                root.note = root.describe(5)
            root.refresh()
            if (code === 0)
                lister.running = true
        }
    }

    Process {
        id: runner
        onExited: code => {
            root.applying = ""
            root.note = code === 0 ? "" : root.describe(code)
            root.refresh()
        }
    }

    IpcHandler {
        target: "spotifytheme"

        function status(): string {
            return "spicetify: " + (root.spicetify ? "yes" : "no") + ", folder: " + root.spotifyDir
                + (root.writable ? " (writable)" : " (not writable)")
                + ", theme: " + (root.currentTheme || "none") + (root.currentScheme ? " / " + root.currentScheme : "")
        }

        function set(id: string, scheme: string): void {
            root.apply(id, scheme)
        }

        function revert(): void {
            root.revert()
        }

        function update(): void {
            root.update()
        }
    }
}
