// Outfit calendar. Pure module — no imports, no DOM. All dates are LOCAL time.
// Festival wins over time of day.

// Chinese New Year: festival runs 1 day before .. 2 days after the first day of
// the lunar year (dates below are the first day of the lunar year).
export const CHINESE_NEW_YEAR = [
  { y: 2027, m: 2, d: 6 },
  { y: 2028, m: 1, d: 26 },
  { y: 2029, m: 2, d: 13 },
  { y: 2030, m: 2, d: 3 },
  { y: 2031, m: 1, d: 23 },
];

// Loy Krathong falls on the 12th night of the 11th lunar month (date drifts).
// NOTE: 2030 is unconfirmed, sources say Nov 10 or 11 — re-check closer to the date.
export const LOY_KRATHONG = [
  { y: 2026, m: 11, d: 25 },
  { y: 2027, m: 11, d: 14 },
  { y: 2028, m: 11, d: 2 },
  { y: 2029, m: 11, d: 21 },
  { y: 2030, m: 11, d: 10 },
];

// Date-range festivals: from/to are inclusive (month is 1-12).
export const FESTIVALS = [
  { id: 'christmas', from: { m: 12, d: 20 }, to: { m: 12, d: 26 } },
  { id: 'newyear',   from: { m: 12, d: 31 }, to: { m: 1,  d: 2 } },
  { id: 'songkran',  from: { m: 4,  d: 12 }, to: { m: 4,  d: 16 } },
  { id: 'halloween', from: { m: 10, d: 29 }, to: { m: 10, d: 31 } },
];

function dateKey(y, m, d) { return y + '-' + m + '-' + d; }

// Set of 'YYYY-M-D' keys that are Chinese New Year festival days.
function cnyKeys() {
  const keys = new Set();
  for (const day of CHINESE_NEW_YEAR) {
    const base = Date.UTC(day.y, day.m - 1, day.d);
    for (let off = -1; off <= 2; off++) {
      const t = new Date(base + off * 86400000);
      keys.add(dateKey(t.getUTCFullYear(), t.getUTCMonth() + 1, t.getUTCDate()));
    }
  }
  return keys;
}
const CNY = cnyKeys();

// Set of 'YYYY-M-D' keys that are Loy Krathong days.
const LOY = new Set(LOY_KRATHONG.map((k) => dateKey(k.y, k.m, k.d)));

function inRange(d, y, from, to) {
  const dm = d.getMonth() + 1, dd = d.getDate();
  if (from.m === to.m) {
    return dm === from.m && dd >= from.d && dd <= to.d;
  }
  // Wraps the year boundary (e.g. Dec 31 .. Jan 2): a December date is in the
  // "from" part, a January date in the "to" part — both in the date's own year.
  if (dm === from.m) return dd >= from.d;
  if (dm === to.m) return dd <= to.d;
  return false;
}

function timeOfDay(d) {
  const h = d.getHours();
  if (h >= 5 && h <= 10) return 'morning';
  if (h >= 11 && h <= 16) return 'day';
  return 'night';
}

// pickOutfit(date) -> outfit id, using the date's LOCAL time.
export function pickOutfit(date) {
  const y = date.getFullYear();
  const m = date.getMonth() + 1;
  const dd = date.getDate();

  for (const f of FESTIVALS) {
    if (inRange(date, y, f.from, f.to)) return f.id;
  }
  if (CNY.has(dateKey(y, m, dd))) return 'chinesenewyear';
  if (LOY.has(dateKey(y, m, dd))) return 'loykrathong';
  // Valentine's Day: checked after Chinese New Year, which wins when they overlap (e.g. 2029).
  if (m === 2 && dd === 14) return 'valentine';
  return timeOfDay(date);
}
