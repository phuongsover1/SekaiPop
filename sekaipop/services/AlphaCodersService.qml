pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import "../modules/common/functions/WallhavenMath.js" as WH
import "../modules/common/functions/AlphaCodersMath.js" as AC

// Alpha Coders (wall.alphacoders.com) as a third source for the Wallpapers picker. Same
// properties and functions as WallhavenService.qml, so WallpaperFace.qml can use either.
// SFW only (the API serves nothing else). Needs a key: scripts/wallpapers/alphacoders.sh.
Singleton {
    id: root

    readonly property string script: Directories.script("wallpapers/alphacoders.sh")
    readonly property string name: "Alpha Coders"
    readonly property string host: "alphacoders.com"
    readonly property string home: "https://wall.alphacoders.com"
    // Where downloads go: the picker's own folder, so they are in "My folder" like any other
    // picture (the picker lists only the folder itself, not folders inside it). They are
    // named alphacoders-<id>.<ext>, which is how "already downloaded" knows them again.
    readonly property string folder: WallpaperService.directory

    // ===== the results =====
    property var items: []
    property int page: 0
    property int lastPage: 0
    property bool loading: false
    // "" | "offline" | "limited" (too many requests) | "failed" | "nokey"
    property string error: ""
    readonly property bool hasMore: root.page > 0 && root.page < root.lastPage
    // A new search is on its way (the results shown are the previous search's).
    readonly property bool refreshing: root.loading && root.page === 0

    // What the current results are for (a new search replaces them, more() adds to them).
    property string query: ""
    property int screenW: 0
    property int screenH: 0

    // ===== the sort and the filters (remembered: settings alphacoders.*) =====
    readonly property string sortInUse: String(SettingsService.get("alphacoders.sort") || "highest_rated")
    readonly property var sorts: AC.SORTS
    readonly property string sortLabel: AC.sortOf(root.sortInUse).short
    readonly property var filters: ({
        categories: WH.CATEGORIES,
        category: String(SettingsService.get("alphacoders.category") || ""),
        shape: String(SettingsService.get("alphacoders.shape") || "landscape"),
        atLeast: String(SettingsService.get("alphacoders.atLeast") || "screen"),
        colour: ""
    })
    readonly property int filterCount: WH.filterCount(root.filters) + (root.filters.category !== "" ? 1 : 0)
    readonly property var categoryChoices: AC.CATEGORIES
    readonly property var opts: Object.assign({ sort: root.sortInUse,
        minWidth: root.screenW, minHeight: root.screenH }, root.filters)
    // The line under the toolbar.
    readonly property string description: AC.describe(Object.assign({ query: root.query }, root.opts))
        + (root.days > 0 && root.saved !== "" ? " \u00b7 " + root.saved : "")

    function setSort(sort) {
        SettingsService.set("alphacoders.sort", sort)
        root.again()
    }

    // key: "category", "shape", "atLeast".
    function setFilter(key, value) {
        SettingsService.set("alphacoders." + key, String(value))
        root.again()
    }

    function resetFilters() {
        SettingsService.set("alphacoders.category", "")
        SettingsService.set("alphacoders.shape", WH.DEFAULT_FILTERS.shape)
        SettingsService.set("alphacoders.atLeast", WH.DEFAULT_FILTERS.atLeast)
        root.again()
    }

    // The same search with the new sort / filters, from page 1. Bindings settle first.
    function again() {
        Qt.callLater(() => root.search(root.query, root.screenW, root.screenH))
    }

    // Ids already in the folder (the "downloaded" mark).
    property var have: ({})

    // ===== the three ways of listing =====
    // Highest rated / Newest: the API's own pages. Random: those pages in a random order,
    // shuffled. Week / Month: every upload of that time gathered, then ranked by views.
    readonly property bool isRandom: root.sortInUse === "random"
    readonly property int days: AC.DAYS[root.sortInUse] || 0
    // Counts searches: an answer for an older one is dropped.
    property int gen: 0
    // random: the pages already shown, and the highest page that may still exist.
    property var used: ({})
    property int randomLast: AC.MAX_PAGE
    // week / month: what was gathered is kept on disk (AlphaCodersMath.js says what an entry
    // is), so an update only reads what isn't there yet. `job` is the update under way.
    property var history: ({})
    property string poolKey: ""
    property var job: null
    // "saved since 10/11, updated 20:45" under the toolbar.
    property string saved: ""

    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/sekaipop/alphacoders-history.json"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: root.history = AC.readHistory(store.text())

    function save() {
        store.setText(JSON.stringify({ version: 1, searches: root.history }))
    }

    // What the toolbar says while gathering ("" otherwise).
    property string gathering: ""

    function search(query, w, h) {
        root.query = String(query || "")
        root.screenW = Math.floor(Number(w)) || 0
        root.screenH = Math.floor(Number(h)) || 0
        root.error = ""
        root.retryAt = 0
        // The results stay until the new ones arrive (the picker dims them meanwhile), so
        // the gallery is never an empty screen while it searches.
        root.page = 0
        root.lastPage = 0
        root.gen++
        root.gathering = ""
        root.loading = true
        limitTimer.stop()
        root.readHave()
        // Bindings on the query and the screen settle before the options are read.
        Qt.callLater(root.start)
    }

    function start() {
        if (root.isRandom) {
            root.used = ({})
            root.randomLast = AC.MAX_PAGE
            root.request(AC.randomPage(root.randomLast, root.used))
        } else if (root.days > 0) {
            // The week and the month share one entry: the same search and filters.
            root.poolKey = AC.searchUrl(Object.assign({}, root.opts, { query: root.query, sort: "newest" }))
                + "|" + root.filters.category
            root.update()
        } else {
            root.request(1)
        }
    }

    // Week / Month: do what the saved entry is missing, or show it.
    function update() {
        const now = Date.now()
        const since = now - root.days * AC.DAY
        let entry = root.history[root.poolKey]
        const plan = AC.planFor(entry, since, now)
        if (plan === "") {
            root.publish()
            return
        }
        if (plan === "fresh") {
            entry = { from: now, to: now, used: now, seen: {}, items: [] }
            root.history[root.poolKey] = entry
        }
        root.job = { plan: plan, started: now, since: since, pages: 0, items: [], seen: [] }
        root.gathering = plan === "new" ? "Checking for new uploads\u2026" : "Gathering uploads\u2026"
        root.request(plan === "old" ? AC.olderPage(entry) : 1)
    }

    function publish() {
        const now = Date.now()
        const entry = root.history[root.poolKey]
        entry.used = now
        root.history = AC.prune(root.history, now)
        root.save()
        root.saved = "saved since " + Qt.formatDateTime(new Date(Math.max(entry.from, now - root.days * AC.DAY)), "d/M")
            + ", updated " + Qt.formatDateTime(new Date(entry.to), "d/M HH:mm")
        root.job = null
        root.gathering = ""
        root.error = ""
        root.page = 1
        root.lastPage = 1
        root.items = AC.ranked(entry.items, now - root.days * AC.DAY)
        root.loading = false
    }

    function more() {
        if (root.loading || root.error !== "" || !root.hasMore)
            return
        root.request(root.isRandom ? AC.randomPage(root.randomLast, root.used) : root.page + 1)
    }

    function retry() {
        if (root.error === "limited" && root.retryIn > 0)
            return
        root.error = ""
        root.request(Math.max(1, root.wantPage))
    }

    // "Too many requests": when trying again makes sense (ms since the epoch; 0 = now), and
    // the time left, ticking (the "Try again in 0:22" key).
    property real retryAt: 0
    property real now: Date.now()
    readonly property real retryIn: Math.max(0, root.retryAt - root.now)
    Timer {
        running: root.retryAt > root.now
        interval: 250
        repeat: true
        onTriggered: root.now = Date.now()
    }

    // ===== requests, under the rate limit =====
    property var sent: []
    property int wantPage: 0

    function request(page) {
        root.wantPage = page
        root.loading = true
        const wait = AC.waitFor(root.sent, Date.now())
        if (wait > 0) {
            if (root.gathering !== "")
                root.gathering = "Waiting for Alpha Coders’ limit (30 a minute)…"
            limitTimer.interval = wait
            limitTimer.restart()
            return
        }
        root.go()
    }

    Timer {
        id: limitTimer
        onTriggered: root.go()
    }

    function go() {
        if (searcher.running) {
            // A newer search waits for the one in flight; its answer is dropped (`forGen`).
            limitTimer.interval = 150
            limitTimer.restart()
            return
        }
        const o = Object.assign({}, root.opts, { query: root.query, page: root.wantPage })
        if (root.days > 0)
            o.sort = "newest"
        root.sent = root.sent.filter(t => Date.now() - t < 60000).concat([Date.now()])
        searcher.forGen = root.gen
        searcher.forPage = root.wantPage
        searcher.forCategory = root.query.trim() !== "" ? root.filters.category : ""
        searcher.out = ""
        searcher.exec(["sh", root.script, "search", AC.searchUrl(o)])
    }

    Process {
        id: searcher
        property int forGen: 0
        property int forPage: 0
        property string forCategory: ""
        // Pages in a row that gave (nearly) nothing.
        property int thin: 0
        property string out: ""

        stdout: StdioCollector {
            onStreamFinished: searcher.out = text
        }

        onExited: (exitCode, exitStatus) => {
            // A search that was replaced while this one ran: not ours any more.
            if (searcher.forGen !== root.gen)
                return
            if (exitCode !== 0) {
                root.gathering = ""
                root.error = exitCode === 3 ? "limited" : (exitCode === 5 ? "offline" : (exitCode === 6 ? "nokey" : "failed"))
                if (exitCode === 3) {
                    root.retryAt = Date.now() + Math.max(60000, AC.waitFor(root.sent, Date.now()))
                    root.now = Date.now()
                }
                root.loading = false
                return
            }
            const r = AC.parseSearch(searcher.out, searcher.forPage, searcher.forCategory)
            if (r.error) {
                root.gathering = ""
                root.error = "failed"
                root.loading = false
                return
            }
            root.error = ""
            if (root.days > 0)
                root.gathered(r)
            else if (root.isRandom)
                root.drawn(r)
            else
                root.listed(r)
        }
    }

    // Highest rated / Newest: one more of the API's pages.
    function listed(r) {
        root.page = r.page
        root.lastPage = r.lastPage
        root.items = r.page <= 1 ? r.items : root.items.concat(r.items)
        root.loading = false
        // A text search filtered by category here can leave a page almost empty:
        // go on to the next one, a few times at most (500 requests a day).
        if (r.page <= 1)
            searcher.thin = 0
        if (searcher.forCategory !== "" && r.items.length < 6 && root.hasMore && searcher.thin < 4) {
            searcher.thin++
            root.request(r.page + 1)
        } else {
            searcher.thin = 0
        }
    }

    // Random: one page picked at random. How many there are isn't known: an empty or short
    // one says where they end, and an empty one means picking again below it.
    function drawn(r) {
        root.used[r.page] = true
        if (r.count === 0)
            root.randomLast = Math.min(root.randomLast, r.page - 1)
        else if (r.count < AC.PAGE_SIZE)
            root.randomLast = r.page
        const next = AC.randomPage(root.randomLast, root.used)
        if (r.items.length === 0 && next > 0 && searcher.thin < 10) {
            searcher.thin++
            root.request(next)
            return
        }
        searcher.thin = 0
        const first = root.page === 0
        root.page = first ? 1 : root.page + 1
        root.lastPage = next > 0 ? root.page + 1 : root.page
        root.items = first ? AC.shuffled(r.items) : root.items.concat(AC.shuffled(r.items))
        root.loading = false
    }

    // Week / Month: one more page of the update.
    function gathered(r) {
        const entry = root.history[root.poolKey]
        const job = root.job
        job.pages++
        const end = r.count < AC.PAGE_SIZE
        const full = job.pages >= AC.GATHER_PAGES
        if (job.plan === "new") {
            // Held back until it joins up with what is saved: half of it would leave a gap.
            job.items = job.items.concat(r.items)
            job.seen = job.seen.concat(r.seen)
            if (!end && !full && r.oldest >= entry.to - AC.REREAD) {
                root.gathering = "Reading new uploads\u2026 " + job.seen.length + " so far"
                root.request(r.page + 1)
                return
            }
            AC.merge(entry, job.items, job.seen)
            entry.to = job.started
            // It may still have to reach further back (a week saved, a month asked).
            root.update()
            return
        }
        // Further down from the newest: every page joins on, so it is saved at once and a
        // stop half way (limit, shell restart) goes on from here.
        AC.merge(entry, r.items, r.seen)
        entry.from = end ? 0 : Math.min(entry.from, r.oldest)
        if (end || full || r.oldest < job.since) {
            if (full)
                entry.from = job.since
            root.publish()
            return
        }
        root.save()
        root.gathering = "Gathering uploads\u2026 " + Object.keys(entry.seen).length + " saved"
        root.request(r.page + 1)
    }

    // ===== what is already downloaded =====
    function readHave() {
        if (!haver.running)
            haver.exec(["sh", root.script, "have", root.folder])
    }

    function downloaded(item) {
        return !!item && root.have[item.id] === true
    }

    // 1430892 -> "1.4 MB"
    function humanSize(bytes) {
        return WH.humanSize(bytes)
    }

    // The file name a download of `item` gets in `folder`.
    function fileNameOf(item) {
        return AC.fileName(item)
    }

    Process {
        id: haver
        stdout: StdioCollector {
            onStreamFinished: {
                const h = {}
                for (const line of text.split("\n")) {
                    if (line !== "")
                        h[line] = true
                }
                root.have = h
            }
        }
    }

    // ===== downloading =====
    // One at a time: the id being fetched ("" = none). A second fetch while one runs
    // replaces what happens when it is done, not the download.
    property string fetching: ""
    property var fetchThen: null
    property var fetchItem: null
    // Bytes so far and 0..1 (from the .part file's size against the size the site gave).
    property real fetched: 0
    readonly property real progress: root.fetchItem ? WH.progress(root.fetched, root.fetchItem.size) : 0
    property bool cancelled: false

    function fetch(item, then) {
        if (!item || typeof item.full !== "string")
            return
        root.fetchThen = then || null
        if (root.fetching === item.id || fetcher.running)
            return
        root.fetching = item.id
        root.fetchItem = item
        root.fetched = 0
        root.cancelled = false
        root.error = ""
        fetcher.exec(["sh", root.script, "download", item.full, root.folder, AC.fileName(item)])
    }

    // Esc while downloading: stop, and set nothing (the script's .part is removed below).
    function cancelFetch() {
        if (!fetcher.running)
            return
        root.cancelled = true
        root.fetchThen = null
        fetcher.signal(15)
    }

    // How far the download is: the size of its .part file, a few times a second.
    Timer {
        running: fetcher.running
        interval: 300
        repeat: true
        onTriggered: {
            if (!sizer.running && root.fetchItem)
                sizer.exec(["sh", "-c", 'stat -c %s "$0" 2>/dev/null || echo 0', root.folder + "/" + AC.fileName(root.fetchItem) + ".part"])
        }
    }

    Process {
        id: sizer
        stdout: StdioCollector {
            onStreamFinished: {
                const n = Number(text.trim())
                if (fetcher.running && n > root.fetched)
                    root.fetched = n
            }
        }
    }

    Process {
        id: fetcher
        property string out: ""

        stdout: StdioCollector {
            onStreamFinished: fetcher.out = text.trim()
        }

        onExited: (exitCode, exitStatus) => {
            const id = root.fetching
            const item = root.fetchItem
            root.fetching = ""
            root.fetchItem = null
            if (root.cancelled) {
                // Stopped: the script killed its curl and removed the .part itself.
                root.cancelled = false
                return
            }
            if (exitCode !== 0 || fetcher.out === "") {
                root.error = exitCode === 3 ? "limited" : (exitCode === 5 ? "offline" : "failed")
                return
            }
            const h = Object.assign({}, root.have)
            h[id] = true
            root.have = h
            const then = root.fetchThen
            root.fetchThen = null
            if (then)
                then(fetcher.out)
        }
    }
}
