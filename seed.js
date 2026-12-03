/**
 * Seed dummy BLE tag location data into Firebase.
 *
 * Path written: tags/{tag_id}/location
 *
 * Setup:
 *   npm install firebase-admin
 *   Download a service account key from:
 *   Firebase Console > Project settings > Service accounts > Generate new private key
 *   Save it as serviceAccountKey.json next to this file.
 *
 * Usage (Realtime Database, default):
 *   node seed.js --db https://YOUR-PROJECT-default-rtdb.firebaseio.com
 *
 * Usage (Firestore):
 *   node seed.js --target firestore
 *
 * Options:
 *   --target  rtdb | firestore     (default: rtdb)
 *   --count   number of tags       (default: 5, first one is your exact sample)
 *   --key     path to service key  (default: ./serviceAccountKey.json)
 *   --db      RTDB URL             (or set FIREBASE_DATABASE_URL)
 *   --clear   delete existing tags/ data first
 */

const { initializeApp, cert } = require("firebase-admin/app");
const { getDatabase } = require("firebase-admin/database");
const { getFirestore } = require("firebase-admin/firestore");

// ---------- CLI args ----------
const args = process.argv.slice(2);
const getArg = (name, def) => {
  const i = args.indexOf(`--${name}`);
  return i !== -1 && args[i + 1] && !args[i + 1].startsWith("--") ? args[i + 1] : def;
};
const target = getArg("target", "rtdb");
const count = parseInt(getArg("count", "5"), 10);
const keyPath = getArg("key", "./serviceAccountKey.json");
const dbUrl = getArg(
  "db",
  process.env.FIREBASE_DATABASE_URL ||
    "https://blerssi-default-rtdb.asia-southeast1.firebasedatabase.app"
);
const clear = args.includes("--clear");

// ---------- Helpers ----------
const r = (n, d = 3) => Number(n.toFixed(d));
const rand = (min, max) => Math.random() * (max - min) + min;

// Anchor positions (metres) used to generate plausible RSSI values
const ANCHORS = {
  anchor_1: { x: 0, y: 0 },
  anchor_2: { x: 10, y: 0 },
  anchor_3: { x: 5, y: 8 },
};

// Your exact sample record from the Docker pipeline
const SAMPLE = {
  tag_id: "AA:BB:CC:DD:EE:FF",
  x: 4.215,
  y: 3.872,
  vx: 0.124,
  vy: -0.053,
  confidence: 0.8912,
  residuals: { anchor_1: 0.312, anchor_2: -0.184, anchor_3: 0.245 },
  rmse_residual: 0.251,
  gdop: 1.42,
  raw_rssi: { anchor_1: -64.0, anchor_2: -71.0, anchor_3: -68.0 },
  filtered_rssi: { anchor_1: -65.2, anchor_2: -70.4, anchor_3: -67.8 },
  solver: "least_squares_huber",
  last_updated: 1733035113.452,
};

function macFor(i) {
  const hex = (n) => n.toString(16).toUpperCase().padStart(2, "0");
  return `AA:BB:CC:DD:EE:${hex(i)}`;
}

function generateTag(i) {
  const x = rand(0.5, 9.5);
  const y = rand(0.5, 7.5);
  const raw = {};
  const filtered = {};
  const residuals = {};

  for (const [name, a] of Object.entries(ANCHORS)) {
    const d = Math.max(0.5, Math.hypot(x - a.x, y - a.y));
    // log-distance path loss model: RSSI = -59 - 20*log10(d)
    const base = -59 - 20 * Math.log10(d);
    raw[name] = r(base + rand(-3, 3), 1);
    filtered[name] = r(base + rand(-1, 1), 1);
    residuals[name] = r(rand(-0.4, 0.4));
  }

  const rmse = Math.sqrt(
    Object.values(residuals).reduce((s, v) => s + v * v, 0) / 3
  );

  return {
    tag_id: macFor(i),
    x: r(x),
    y: r(y),
    vx: r(rand(-0.3, 0.3)),
    vy: r(rand(-0.3, 0.3)),
    confidence: r(rand(0.6, 0.98), 4),
    residuals,
    rmse_residual: r(rmse),
    gdop: r(rand(1.1, 2.8), 2),
    raw_rssi: raw,
    filtered_rssi: filtered,
    solver: "least_squares_huber",
    last_updated: r(Date.now() / 1000, 3),
  };
}

// ---------- Build records ----------
const records = [{ ...SAMPLE }];
for (let i = 1; i < count; i++) records.push(generateTag(i));

// ---------- Firebase init ----------
let serviceAccount;
try {
  serviceAccount = require(require("path").resolve(keyPath));
} catch (e) {
  console.error(`Could not load service account key at "${keyPath}".`);
  console.error("Download it from Firebase Console > Project settings > Service accounts.");
  process.exit(1);
}

const initOptions = { credential: cert(serviceAccount) };
if (target === "rtdb") {
  if (!dbUrl) {
    console.error("Realtime Database URL missing. Pass --db <url> or set FIREBASE_DATABASE_URL.");
    process.exit(1);
  }
  initOptions.databaseURL = dbUrl;
}
initializeApp(initOptions);

// ---------- Seed ----------
async function seedRtdb() {
  const db = getDatabase();
  if (clear) {
    await db.ref("tags").remove();
    console.log("Cleared tags/");
  }
  for (const rec of records) {
    await db.ref(`tags/${rec.tag_id}/location`).set(rec);
    console.log(`Wrote tags/${rec.tag_id}/location`);
  }
}

async function seedFirestore() {
  const db = getFirestore();
  if (clear) {
    const snap = await db.collection("tags").get();
    for (const doc of snap.docs) {
      const sub = await doc.ref.collection("location").get();
      for (const s of sub.docs) await s.ref.delete();
      await doc.ref.delete();
    }
    console.log("Cleared tags collection");
  }
  for (const rec of records) {
    // Firestore paths must alternate collection/doc, so the record lives at
    // tags/{tag_id}/location/latest
    await db.doc(`tags/${rec.tag_id}`).set({ tag_id: rec.tag_id }, { merge: true });
    await db.doc(`tags/${rec.tag_id}/location/latest`).set(rec);
    console.log(`Wrote tags/${rec.tag_id}/location/latest`);
  }
}

(async () => {
  try {
    if (target === "firestore") await seedFirestore();
    else await seedRtdb();
    console.log(`\nDone. Seeded ${records.length} tags into ${target}.`);
    process.exit(0);
  } catch (err) {
    console.error("Seeding failed:", err.message);
    process.exit(1);
  }
})();
