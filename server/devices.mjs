// W21-6: whether the device a run says it is played on could be playing it (owner,
// 2026-12-24: "to see if they are using emulators or very old versions that likely aren't
// legitimate. Also, you look at screen size to see if they are playing on the screen too
// small for the game to even play, or if there is no screen."). What cannot be is refused;
// what is only odd is flagged for the owner and refused nothing (server/review.mjs).
// Everything here is the device's own word, which a careful cheat can copy: these checks
// catch the careless ones.

// The engine needs WebAssembly SIMD (Godot 4.5) and will not start in anything older.
const oldest = { chrome: 91, firefox: 89, safari: 16.4 };
// Smaller than any phone that can run those browsers (the smallest are 320 by 533, and a
// folded one 280 by 653). At 240 across, a button is 20 points tall.
const least = { short: 240, long: 400 };

const automated = /HeadlessChrome|PhantomJS|Puppeteer|Playwright|Selenium|jsdom|bot\b|crawler|spider/i;
const emulated = /\bsdk_g?phone|Android SDK built for|Emulator|Genymotion|BlueStacks|\bNox\b|LDPlayer|MEmu|\bgoldfish\b|\branchu\b|VirtualBox/i;

export function validDevice(device) {
  return device !== null && typeof device === "object" && !Array.isArray(device)
    && Object.keys(device).sort().join() === "driven,screen,touch,ua"
    && typeof device.ua === "string" && device.ua.length <= 512 && typeof device.driven === "boolean"
    && Number.isSafeInteger(device.touch) && device.touch >= 0
    && Array.isArray(device.screen) && device.screen.length === 2 && device.screen.every(side => Number.isFinite(side) && side >= 0 && side <= 100_000);
}

// The browser a user agent names, by the engine that matters, and its version: null when it
// is no browser, version 0 when it does not say.
export function browserOf(ua) {
  if (!ua.startsWith("Mozilla/5.0 (")) return null;
  const version = pattern => Number(ua.match(pattern)?.[1]?.replace("_", ".") ?? 0);
  // On an iPhone every browser is Safari's engine, as old as the system.
  if (/\((?:iPhone|iPad|iPod)/.test(ua)) return { engine: "safari", version: version(/ OS (\d+_\d+)/) };
  if (/Firefox\//.test(ua)) return { engine: "firefox", version: version(/Firefox\/(\d+)/) };
  if (/Chrome\//.test(ua)) return { engine: "chrome", version: version(/Chrome\/(\d+)/) };
  if (/AppleWebKit\//.test(ua)) return { engine: "safari", version: version(/Version\/(\d+\.\d+)/) };
  return null;
}

// Why a device cannot be playing, or "".
export function refusalOf({ ua, screen, driven }) {
  const browser = browserOf(ua);
  if (driven || automated.test(ua)) return "Driven by a program";
  if (!browser) return "Not a browser";
  if (browser.version && browser.version < oldest[browser.engine]) return "A browser too old to start the game";
  if (Math.min(...screen) < least.short || Math.max(...screen) < least.long) return "No screen, or one too small to play on";
  return "";
}

// What is odd about it. An iPad honestly calls itself a Mac, and one opened from its Home
// Screen names no version, so neither is.
export function flagsOf({ ua, screen, touch }, agent) {
  const flags = [];
  const browser = browserOf(ua);
  const phone = /\(iPhone/.test(ua) || /Android.*Mobile/.test(ua);
  if (emulated.test(ua)) flags.push("Looks like an emulator");
  if (browser && !browser.version && !(/\(Macintosh/.test(ua) && touch > 0)) flags.push("Browser names no version");
  if (phone && touch === 0) flags.push("A phone with no touch screen");
  if (phone && Math.min(...screen) > 1000) flags.push("A phone with a desktop's screen");
  if (agent !== undefined && agent !== ua) flags.push("Another browser sent the request");
  return flags;
}

// The same device, give or take an update of its browser.
export function sameDevice(was, now) {
  const kind = ua => ua.replace(/[\d._]+/g, "");
  return kind(was.ua) === kind(now.ua);
}
