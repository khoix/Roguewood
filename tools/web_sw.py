#!/usr/bin/env python3
"""WEB-SW1: make the Web export's service worker never fail a page load.

Owner, 2026-12-07: "Getting intermittent page load errors now" (Safari: "FetchEvent.respondWith
received an error: TypeError: Load failed").

Godot's generated worker (build/web/index.service.worker.js) answers a page load from its store
only when the address is exactly `index.html`. Any other address (the site's folder, `/Roguewood/`,
or a query) goes to the network, and a network error there is not caught, so Safari shows its
error page instead of the stored game. This rewrites the worker's fetch handler, after export:

- With the whole game stored, a page load at the folder, at `index.html` or with any query is the
  stored `index.html` (the page reads its own address, so a query still works).
- Otherwise the network, as before. If that fails: the stored page when the game is stored, else
  Godot's offline page, else a small page with a Try Again link. Never an error.
- A failed navigation preload falls back to a plain fetch; a failed cache write is ignored.
- Other requests (the engine, the game) keep Godot's behaviour, except that one asking for a fresh
  copy (`cache: 'reload'` or `'no-store'`) goes to the network: WEB-VER's launch check refreshes the
  browser's own copies of the start files that way (tools/web_version.py).
- MUSIC-LOAD: a League track (`music/…`, tools/web_music.py) is kept in its own store, across
  deploys, and served from it once fetched.

Usage: python3 tools/web_sw.py [build/web/index.service.worker.js]
Run by tools/web_post.py (every Web build path calls it after `--export-release Web`).
"""
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MARK = "// WEB-SW1 (tools/web_sw.py)"

HANDLER = MARK + r""": a page load never fails while the game is stored.
async function fetchAndCache(event, cache, isCacheable) {
	let response = null;
	try {
		response = await event.preloadResponse;
	} catch (e) {
		response = null; // a failed preload: fetch it again
	}
	if (response == null) {
		response = await self.fetch(event.request);
	}
	if (ENSURE_CROSSORIGIN_ISOLATION_HEADERS) {
		response = ensureCrossOriginIsolationHeaders(response);
	}
	if (isCacheable && response.ok) {
		cache.put(event.request, response.clone()).catch(() => {});
	}
	return response;
}

function isolated(response) {
	return ENSURE_CROSSORIGIN_ISOLATION_HEADERS ? ensureCrossOriginIsolationHeaders(response) : response;
}

async function fallbackPage(cache, stored) {
	const page = (stored ? await cache.match(CACHED_FILES[0]) : null) || await caches.match(OFFLINE_URL);
	if (page) {
		return isolated(page);
	}
	return new Response('<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
		+ '<body style="background:#0b1116;color:#f4e6cd;font:18px system-ui,sans-serif;text-align:center;padding:30vh 16px 0">'
		+ 'Roguewood couldn’t reach the network.<p><a style="color:#e7bc70" href="">Try again</a></p></body>',
		{ headers: { 'Content-Type': 'text/html; charset=utf-8' } });
}

// MUSIC-LOAD (W18-10, tools/web_music.py): the League tracks, fetched when a run needs them, are
// kept in their own store, which a new deploy leaves alone (so they are not fetched again). A
// track's version is in its query: a newer one replaces the older copy.
const MUSIC_CACHE = 'Roguewood-music';
// On the very first install the open page is not yet this worker's, so the tracks it fetches
// would not be kept: the first worker takes the page over once active. (Later workers wait for
// Godot's own update flow, as before.)
let firstInstall = false;
self.addEventListener('install', () => {
	firstInstall = !self.registration.active;
});
self.addEventListener('activate', (event) => {
	if (firstInstall) {
		event.waitUntil(self.clients.claim());
	}
});
async function musicTrack(event) {
	const request = event.request;
	const cache = await caches.open(MUSIC_CACHE);
	const stored = await cache.match(request);
	if (stored) {
		return isolated(stored);
	}
	const response = await fetch(request);
	if (response.ok) {
		// The copy is stored while the game reads the track, never before: Safari can hold
		// one branch of a split stream until the other is read, so waiting for the store
		// first left the game's request hanging (owner's phone, 2026-12-10).
		const copy = response.clone();
		const path = new URL(request.url).pathname;
		event.waitUntil((async () => {
			const older = (await cache.keys()).filter((k) => new URL(k.url).pathname === path);
			await Promise.all(older.map((k) => cache.delete(k)));
			await cache.put(request, copy);
		})().catch(() => {}));
	}
	return isolated(response);
}

self.addEventListener('fetch', (event) => {
	const isNavigate = event.request.mode === 'navigate';
	const url = event.request.url || '';
	const referrer = event.request.referrer || '';
	const base = referrer.slice(0, referrer.lastIndexOf('/') + 1);
	const local = url.startsWith(base) ? url.replace(base, '') : '';
	const isCacheable = FULL_CACHE.some((v) => v === local) || (base === referrer && base.endsWith(CACHED_FILES[0]));
	const scope = self.registration ? self.registration.scope : base;
	// A nested preview installs its own worker. Never return the parent game for its first visit.
	if (url.startsWith(scope + "astra/") || url === scope + "astra") return;
	if (!isNavigate && url.startsWith(scope) && url.slice(scope.length).startsWith('music/')) {
		event.respondWith(musicTrack(event));
		return;
	}
	if (isNavigate) {
		event.respondWith((async () => {
			const cache = await caches.open(CACHE_NAME);
			const fullCache = await Promise.all(FULL_CACHE.map((name) => cache.match(name)));
			const stored = !fullCache.some((v) => v === undefined);
			const path = new URL(url).pathname;
			const leaf = path.slice(path.lastIndexOf('/') + 1);
			if (stored && (leaf === '' || leaf === CACHED_FILES[0])) {
				return isolated(fullCache[0]); // the stored index.html, at the folder or with a query
			}
			try {
				return await fetchAndCache(event, cache, isCacheable);
			} catch (e) {
				console.error('Network error: ', e); // eslint-disable-line no-console
				return fallbackPage(cache, stored);
			}
		})());
	} else if (isCacheable && event.request.cache !== 'reload' && event.request.cache !== 'no-store') {
		event.respondWith((async () => {
			const cache = await caches.open(CACHE_NAME);
			const cached = await cache.match(event.request);
			if (cached != null) {
				return isolated(cached);
			}
			return fetchAndCache(event, cache, isCacheable);
		})());
	} else if (ENSURE_CROSSORIGIN_ISOLATION_HEADERS) {
		event.respondWith((async () => isolated(await fetch(event.request)))());
	}
});

"""


def patch(text: str) -> str:
    if MARK in text:
        return text
    start = text.index("/**\n * Calls fetch and cache the result if it is cacheable")
    end = text.index("self.addEventListener('message'")
    for needed in ("const CACHE_NAME", "const OFFLINE_URL", "const CACHED_FILES", "const FULL_CACHE",
                   "const ENSURE_CROSSORIGIN_ISOLATION_HEADERS", "function ensureCrossOriginIsolationHeaders"):
        if needed not in text[:start]:
            raise RuntimeError("Godot's service worker changed: %s is missing; review tools/web_sw.py" % needed)
    return text[:start] + HANDLER + text[end:]


def main() -> int:
    target = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build/web/index.service.worker.js"
    text = target.read_text(encoding="utf-8")
    patched = patch(text)
    if patched != text:
        target.write_text(patched, encoding="utf-8")
        print("WEB-SW1: patched", target)
    else:
        print("WEB-SW1: already patched", target)
    return 0


if __name__ == "__main__":
    sys.exit(main())
