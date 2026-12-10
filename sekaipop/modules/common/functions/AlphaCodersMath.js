.pragma library
.import "WallhavenMath.js" as WH

// Alpha Coders (API 4.0, https://api.alphacoders.com/api/instructions) as a source for the
// Wallpapers picker: the URL, the answer read into the picker's items, and file names.

var API = "https://api.alphacoders.com/4.0"
var PAGE_SIZE = 30
var MAX_PAGE = 200      // a personal key's limit

var SORTS = [
    { mode: "highest_rated", label: "Highest rated", short: "Top" },
    { mode: "newest", label: "Newest", short: "Latest" },
    { mode: "week", label: "Most viewed this week", short: "Views · Week" },
    { mode: "month", label: "Most viewed this month", short: "Views · Month" },
    { mode: "random", label: "Random", short: "Random" }
]

// "week" and "month" are made here: the API can't rank by views or limit by date, so every
// upload of that time is gathered (newest first) and ranked. DAYS: how far back.
var DAYS = { week: 7, month: 30 }
var GATHER_PAGES = 60   // never more requests than this for one ranking

// ===== the history of what was gathered (AlphaCodersService.qml keeps it on disk) =====
// One entry per search + filters: { from, to, used, seen: { id: created }, items }.
// Every upload from `from` up to `to` (the last update) has been read.
var DAY = 86400000
var REREAD = 3 * DAY        // read again this far before `to`: new pictures' views still move
var KEEP = 31 * DAY         // older than this is dropped
var KEEP_SEARCHES = 6

// What an update has to do: "fresh" (nothing to reuse), "new" (read what came since),
// "old" (reach further back) or "" (it has everything).
function planFor(entry, since, now) {
    if (!entry || entry.to - REREAD <= since)
        return "fresh"
    if (now - entry.to > 3600000)
        return "new"
    return entry.from > since ? "old" : ""
}

// `entry` with one answer added; a picture read again replaces the old one.
function merge(entry, items, seen) {
    var fresh = {}
    items.forEach(function (it) { fresh[it.id] = true })
    entry.items = entry.items.filter(function (it) { return !fresh[it.id] }).concat(items)
    seen.forEach(function (s) { entry.seen[s.id] = s.created })
}

// The page to go on from, to reach further back (one page of overlap).
function olderPage(entry) {
    return Math.max(1, Math.floor(Object.keys(entry.seen).length / PAGE_SIZE))
}

// Drop what is too old, and the searches not looked at for longest.
function prune(history, now) {
    var limit = now - KEEP
    var keys = Object.keys(history).sort(function (a, b) { return history[b].used - history[a].used })
    var out = {}
    keys.slice(0, KEEP_SEARCHES).forEach(function (k) {
        var e = history[k]
        e.items = e.items.filter(function (it) { return it.created >= limit })
        for (var id in e.seen) {
            if (e.seen[id] < limit)
                delete e.seen[id]
        }
        e.from = Math.max(e.from, limit)
        out[k] = e
    })
    return out
}

function readHistory(text) {
    try {
        var j = JSON.parse(String(text || ""))
        return j && j.version === 1 && j.searches ? j.searches : {}
    } catch (e) {
        return {}
    }
}

function sortOf(id) {
    for (var i = 0; i < SORTS.length; i++) {
        if (SORTS[i].mode === id)
            return SORTS[i]
    }
    return SORTS[0]
}

// A page for "random" out of 1..last that isn't in `used`, or 0 when all are.
function randomPage(last, used) {
    var left = []
    for (var i = 1; i <= last; i++) {
        if (!used[i])
            left.push(i)
    }
    return left.length ? left[Math.floor(Math.random() * left.length)] : 0
}

function shuffled(list) {
    var a = list.slice()
    for (var i = a.length - 1; i > 0; i--) {
        var j = Math.floor(Math.random() * (i + 1))
        var t = a[i]
        a[i] = a[j]
        a[j] = t
    }
    return a
}

// The gathered pictures no older than `since` (ms), most viewed first, each once.
function ranked(list, since) {
    var seen = {}
    return list.filter(function (it) {
        if (seen[it.id] || it.created < since)
            return false
        seen[it.id] = true
        return true
    }).sort(function (a, b) { return b.views - a.views })
}

// "2026-12-09 15:59:33" as ms (0 when unreadable).
function timeOf(s) {
    return Date.parse(String(s || "").replace(" ", "T") + "Z") || 0
}

// Alpha Coders' categories are tags: `tag` is the tag's id, `name` what pictures carry.
var CATEGORIES = [
    { id: "anime", label: "Anime", tag: 125132, name: "anime" },
    { id: "videogame", label: "Video Game", tag: 961, name: "video game" },
    { id: "movie", label: "Movie", tag: 763, name: "movie" },
    { id: "tvshow", label: "TV Show", tag: 29668, name: "tv show" },
    { id: "fantasy", label: "Fantasy", tag: 424, name: "fantasy" },
    { id: "scifi", label: "Sci-Fi", tag: 1146, name: "sci fi" },
    { id: "nature", label: "Nature", tag: 15638, name: "nature" },
    { id: "animal", label: "Animal", tag: 125194, name: "animal" },
    { id: "artistic", label: "Artistic", tag: 132731, name: "artistic" }
]

function categoryOf(id) {
    for (var i = 0; i < CATEGORIES.length; i++) {
        if (CATEGORIES[i].id === id)
            return CATEGORIES[i]
    }
    return null
}

// width / height bounds for the shapes of the Filters card.
var RATIOS = { "landscape": [1.2, 10], "16x9": [1.76, 1.79], "16x10": [1.59, 1.61],
    "21x9": [2.3, 2.45], "32x9": [3.5, 3.6] }

// `o`: { query, category, sort, shape, atLeast, minWidth, minHeight, page }. The key is added by
// scripts/wallpapers/alphacoders.sh.
function searchUrl(o) {
    var p = ["content_type=wallpaper"]
    var q = String(o.query || "").trim().slice(0, 128)
    if (q !== "")
        p.push("term=" + encodeURIComponent(q))
    p.push("sort=" + (o.sort === "newest" ? "newest" : "highest_rated"))
    var size = WH.atLeastSize(o)
    if (size !== "") {
        var wh = size.split("x")
        p.push("width=" + wh[0], "height=" + wh[1], "operator=min")
    }
    var r = RATIOS[WH.shapeOf(o.shape).id]
    if (r)
        p.push("min_ratio=" + r[0], "max_ratio=" + r[1])
    var page = Math.floor(Number(o.page))
    if (page > 1)
        p.push("page=" + page)
    var cat = categoryOf(o.category)
    var path = q !== "" ? "/search?" : (cat ? "/tags/" + cat.tag + "?" : "/contents?")
    return API + path + p.join("&")
}

// { items, page, lastPage } or { error }. The API gives no total: a full page means
// there may be another one. `category`: keep only pictures tagged with it (a text search
// can't ask the API for both).
function parseSearch(text, page, category) {
    var cat = categoryOf(category)
    var j = null
    try {
        j = JSON.parse(String(text || ""))
    } catch (e) {
        return { error: "unreadable" }
    }
    if (!j || j.success === false || !Array.isArray(j.contents))
        return { error: "unreadable" }
    var items = []
    for (var i = 0; i < j.contents.length; i++) {
        var d = j.contents[i]
        if (!d || !/^[0-9]+$/.test(String(d.content_id)) || typeof d.src !== "string")
            continue
        if (cat && !(Array.isArray(d.tags) && d.tags.some(function (t) { return String(t.name).toLowerCase() === cat.name })))
            continue
        var w = Number(d.width) || 0, h = Number(d.height) || 0
        items.push({
            id: String(d.content_id),
            page: typeof d.url_page === "string" && d.url_page.indexOf("https://") === 0 ? d.url_page : "https://wall.alphacoders.com",
            full: d.src,
            thumb: d.thumb_800 || d.thumb || d.thumb_350 || "",
            small: d.thumb_350 || d.thumb || "",
            width: w,
            height: h,
            resolution: w && h ? w + "x" + h : "",
            size: Number(d.file_size) || 0,
            type: WH.extOf(d.src),
            category: "",
            created: timeOf(d.created),
            views: Number(d.view_count) || 0,
            favourites: Number(d.favorite_count) || 0,
            colours: []
        })
    }
    var more = j.contents.length >= PAGE_SIZE && page < MAX_PAGE
    var oldest = j.contents.length ? timeOf(j.contents[j.contents.length - 1].created) : 0
    return { items: items, page: page, lastPage: more ? page + 1 : page, count: j.contents.length, oldest: oldest,
        seen: j.contents.map(function (d) { return { id: String(d.content_id), created: timeOf(d.created) } }) }
}

function fileName(item) {
    return "alphacoders-" + item.id + "." + (item.type || WH.extOf(item.full))
}

// A personal key allows 30 a minute; stay under it.
function waitFor(times, now) {
    var recent = times.filter(function (t) { return now - t < 60000 })
    if (recent.length < 28)
        return 0
    return 60000 - (now - Math.min.apply(null, recent)) + 50
}

// The line under the toolbar.
function describe(o) {
    var q = String(o.query || "").trim()
    var what = sortOf(o.sort).label
    var parts = q !== "" ? ["“" + q + "” on Alpha Coders"] : [what + " on Alpha Coders"]
    if (q !== "" && o.sort !== "highest_rated")
        parts.push(what.toLowerCase())
    var cat = categoryOf(o.category)
    if (cat)
        parts.push(cat.label)
    var size = WH.atLeastSize(o)
    if (size !== "")
        parts.push(size.replace("x", "×") + " and up")
    var shape = WH.shapeOf(o.shape)
    if (shape.id !== "any")
        parts.push(shape.id === "landscape" ? "landscape" : shape.label)
    return parts.join(" · ")
}
