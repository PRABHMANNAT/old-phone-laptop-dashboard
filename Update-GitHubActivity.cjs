const agent = "http://127.0.0.1:8765/api/push/github-activity";
const day = 86_400_000;
const dateKey = (time) => new Date(time).toISOString().slice(0, 10);

async function request(url, options) {
  const response = await fetch(url, {
    signal: AbortSignal.timeout(8_000),
    headers: { "User-Agent": "PhoneBox-GitHub-Activity/1.0" },
    ...options,
  });
  if (url === agent && !options && response.status === 404) return null;
  if (!response.ok) throw new Error(`HTTP ${response.status} from ${new URL(url).host}`);
  return response;
}

function contributionCalendar(html) {
  const tooltips = new Map(
    Array.from(html.matchAll(/<tool-tip\b[^>]*\bfor="([^"]+)"[^>]*>\s*(No|[\d,]+)\s+contributions?\b/gi),
      ([, id, count]) => [id, count.toLowerCase() === "no" ? 0 : Number(count.replaceAll(",", ""))]),
  );
  const cells = Array.from(html.matchAll(/<td\b[^>]*\bdata-date="(\d{4}-\d{2}-\d{2})"[^>]*>/g), ([tag, date]) => {
    const id = tag.match(/\bid="(contribution-day-component-[^"]+)"/)?.[1];
    const level = tag.match(/\bdata-level="([0-4])"/)?.[1];
    const count = tooltips.get(id);
    if (!Number.isSafeInteger(count) || level === undefined) throw new Error("A GitHub graph day is missing its data");
    return [date, count, Number(level)];
  }).sort(([a], [b]) => a.localeCompare(b));

  if (cells.length < 360 || cells.length > 373 || cells.some(([date], i) =>
    i > 0 && Date.parse(date) - Date.parse(cells[i - 1][0]) !== day)) {
    throw new Error("GitHub did not return a complete profile calendar");
  }
  return cells;
}

async function commitsThisWeek(login, now) {
  const days = [];
  let latest = null;
  for (let offset = 6; offset >= 0; offset--) {
    const date = dateKey(now - offset * day);
    const q = `author:${login} is:public author-date:${date}T00:00:00Z..${date}T23:59:59Z`;
    const url = new URL("https://api.github.com/search/commits");
    url.search = new URLSearchParams({ q, sort: "author-date", order: "desc", per_page: "1" });
    const response = await request(url, {
      headers: { "User-Agent": "PhoneBox-GitHub-Activity/1.0", Accept: "application/vnd.github+json" },
    });
    const result = await response.json();
    const count = result.total_count;
    if (result.incomplete_results !== false || !Number.isSafeInteger(count) || count < 0) {
      throw new Error("GitHub returned incomplete commit counts");
    }
    days.push([date, count]);
    const item = result.items?.[0];
    if (item?.author?.login?.toLowerCase() === login.toLowerCase() && item.repository?.private === false) {
      latest = {
        date: item.commit.author.date,
        subject: item.commit.message.split(/\r?\n/)[0].slice(0, 120),
        repo: item.repository.full_name,
        sha: item.sha.slice(0, 7),
      };
    }
  }
  return { days, latest, checkedAt: now };
}

async function run(login) {
  if (!/^[a-z0-9](?:[a-z0-9-]{0,37}[a-z0-9])?$/i.test(login)) throw new Error("Supply a GitHub username");
  const cached = await request(agent);
  const current = cached ? (await cached.json()).data : null;
  const previous = current?.login?.toLowerCase() === login.toLowerCase() ? current : {};
  const now = Date.now();
  if (Math.min(previous.calendar?.checkedAt ?? 0, previous.commits?.checkedAt ?? 0) > now - 10 * 60_000) return;
  const next = { ...previous, login };
  try {
    const response = await request("https://github.com/users/" + login + "/contributions");
    next.calendar = { checkedAt: now, days: contributionCalendar(await response.text()) };
  } catch (error) {
    console.warn(error.message);
  }
  try {
    next.commits = await commitsThisWeek(login, now);
  } catch (error) {
    console.warn(error.message);
  }
  await request(agent, {
    method: "PUT",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(next),
  });
  if (!next.calendar || !next.commits) throw new Error("A GitHub activity source is unavailable");
}

if (require.main === module) {
  run(process.argv[2] ?? "").catch((error) => { console.error(error.message); process.exitCode = 1; });
}
module.exports = { contributionCalendar };
