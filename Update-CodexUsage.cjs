const agent = "http://127.0.0.1:8765";
const tracker = agent + "/api/push/codex-usage-tracker";
const source = "https://nextreset.org/api/v1/events.json";
const hour = 3_600_000;
const day = 24 * hour;

async function request(url, options) {
  const response = await fetch(url, { signal: AbortSignal.timeout(8_000), ...options });
  if (url === tracker && !options && response.status === 404) return null;
  if (!response.ok) throw new Error(`HTTP ${response.status} from ${new URL(url).host}`);
  return response;
}

function globalResets(dataset, now) {
  const dataAsOf = Date.parse(dataset.dataAsOf);
  if (dataset.schemaVersion !== "1.0" || !Number.isFinite(dataAsOf) || !Array.isArray(dataset.events)) {
    throw new Error("NextReset returned an unsupported dataset");
  }
  const revisions = new Map();
  for (const event of dataset.events) {
    if (event.resetType !== "automatic_global" || !event.eventId || !Number.isSafeInteger(event.revision)) continue;
    if (event.revision > (revisions.get(event.eventId)?.revision ?? -1)) revisions.set(event.eventId, event);
  }
  const underway = new Set(["rolling_out", "rollout", "rollout_started"]);
  const pending = [];
  const confirmed = [];
  for (const event of revisions.values()) {
    const { eventId, revision, sourceUrl, lifecycle, verificationStatus } = event;
    if (verificationStatus !== "primary_verified" || !/^https:\/\//.test(sourceUrl ?? "")) continue;
    const evidence = event.evidence?.find((item) => item.sourceUrl === sourceUrl &&
      item.tier === "primary" && item.verificationStatus === "primary_verified");
    if (!evidence) continue;
    const record = {
      eventId, revision, sourceUrl, lifecycle, verificationStatus,
      plans: Array.isArray(event.affectedPlans) ? event.affectedPlans : [],
    };
    const confirmedAt = Date.parse(event.confirmedAt);
    if (lifecycle === "confirmed" && evidence.role === "confirmation" && confirmedAt <= now) {
      confirmed.push({ ...record, confirmedAt });
    }
    const announcementAt = Date.parse(event.announcementAt) || Date.parse(evidence.publishedAt);
    if ((lifecycle === "announced" || underway.has(lifecycle)) &&
        ["announcement", "rollout"].includes(evidence.role) && announcementAt <= now) {
      pending.push({
        ...record, announcementAt, rollingOut: underway.has(lifecycle),
        expectedAt: Date.parse(event.expectedAt) || null,
        targetDay: event.targetDay ?? null,
        targetWindow: event.targetWindowText ?? null,
      });
    }
  }
  return {
    dataAsOf, fetchedAt: now,
    latest: confirmed.sort((a, b) => b.confirmedAt - a.confirmedAt).slice(0, 10),
    upcoming: pending.sort((a, b) => b.announcementAt - a.announcementAt)[0] ?? null,
  };
}

function quotaHistory(previous, providers, now) {
  const recent = previous.filter(({ at }) => at >= now - 2 * day);
  const codex = providers.find(({ id }) => id === "codex");
  if (!codex || codex.error || !Number.isFinite(codex.updatedAt) ||
      codex.updatedAt < now - hour || recent.some(({ at }) => at === codex.updatedAt)) return recent;
  const windows = (codex.limits ?? [])
    .filter(({ percent, resetsAt }) => Number.isFinite(percent) && percent >= 0 && percent <= 100 && resetsAt > now)
    .map(({ label, percent, resetsAt, windowSec }) => ({ label, percent, resetsAt, windowSec }));
  if (windows.length) recent.push({ at: codex.updatedAt, plan: codex.plan, windows });
  return recent.slice(-192);
}

async function update() {
  const current = await request(tracker);
  const previous = current ? (await current.json()).data : {};
  const next = { globalResets: previous.globalResets, history: previous.history ?? [] };
  const now = Date.now();
  if (!next.globalResets?.fetchedAt || now - next.globalResets.fetchedAt >= 10 * 60_000) {
    try {
      const response = await request(source, {
        headers: { "User-Agent": "PhoneBox-Codex-Usage/1.0 (+https://github.com/PRABHMANNAT/phonebox-dual-clock)", Accept: "application/json" },
      });
      next.globalResets = globalResets(await response.json(), now);
    } catch (error) {
      console.warn(error.message);
    }
  }
  try {
    const response = await request(agent + "/api/quotas");
    next.history = quotaHistory(previous.history ?? [], (await response.json()).providers ?? [], now);
  } catch (error) {
    console.warn(error.message);
  }
  if (JSON.stringify(next) !== JSON.stringify(previous)) {
    await request(tracker, {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(next),
    });
  }
}

if (require.main === module) {
  update().catch((error) => { console.error(error.message); process.exitCode = 1; });
}
module.exports = { globalResets, quotaHistory };
