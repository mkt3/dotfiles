// Enable the advanced Calendar service (v3). Keep the existing getEvents trigger.
function getEvents() {
  exportEvents_(false);
}

function previewEvents() {
  exportEvents_(true);
}

function exportEvents_(preview) {
  const props = PropertiesService.getScriptProperties();
  const work = props.getProperty("WORK_FOLDER_ID");
  const home = props.getProperty("HOME_FOLDER_ID");
  const family = props.getProperty("FAMILY_CALENDAR_ID");
  if (!!work === !!home) throw new Error("Set exactly one of WORK_FOLDER_ID and HOME_FOLDER_ID");
  if (home && (!family || family === "primary"))
    throw new Error("Set FAMILY_CALENDAR_ID to the shared calendar ID");
  if (home && Calendar.Calendars.get("primary").id === Calendar.Calendars.get(family).id)
    throw new Error("FAMILY_CALENDAR_ID must differ from the primary calendar");
  const sources = work
    ? [{name: "Work", calendar: "primary", excluded: ["自宅", "オフィス"]}]
    : [{name: "Personal", calendar: "primary"}, {name: "Home", calendar: family}];
  const lock = LockService.getScriptLock();
  if (!lock.tryLock(1000)) {
    if (preview) throw new Error("Export in progress. Retry preview later.");
    return;
  }
  try {
    const zone = Session.getScriptTimeZone();
    const now = new Date();
    const options = {
      singleEvents: true, showDeleted: true, maxResults: 2500,
      timeMin: new Date(now.getFullYear(), now.getMonth(), now.getDate() - 7).toISOString(),
      timeMax: new Date(now.getFullYear() + 1, now.getMonth(), now.getDate()).toISOString(),
      timeZone: zone,
      fields: "nextPageToken,items(id,status,summary,updated,start,end,htmlLink)"
    };
    const folder = DriveApp.getFolderById(work || home);
    const outputs = sources.map(source => {
      const events = [];
      const params = {...options};
      do {
        const page = Calendar.Events.list(source.calendar, params);
        events.push(...(page.items || []));
        params.pageToken = page.nextPageToken;
      } while (params.pageToken);
      const content = renderCalendar(events, zone, source);
      const name = source.name + ".org";
      const files = folder.getFilesByName(name);
      const file = files.hasNext() ? files.next() : null;
      if (files.hasNext()) throw new Error("Multiple files named " + name);
      const changed = !file || file.getBlob().getDataAsString() !== content;
      return {name, content, file, changed};
    });
    for (const {name, content, file, changed} of outputs) {
      if (preview) {
        const count = (content.match(/^\* /gm) || []).length;
        const cancelled = (content.match(/^#\+GCAL_CANCELLED: /gm) || []).length;
        const action = !file ? "create" : changed ? "update" : "unchanged";
        console.log(`${name}: events=${count}, cancelled=${cancelled}, ${action}`);
      } else if (!file) {
        folder.createFile(name, content, MimeType.PLAIN_TEXT);
      } else if (changed) {
        file.setContent(content);
      }
    }
  } finally {
    lock.releaseLock();
  }
}

function renderCalendar(events, zone, source) {
  const cancelled = [];
  const rows = [];
  const format = (date, pattern) => Utilities.formatDate(date, zone, pattern);
  // A Calendar date is a civil day, independent of the UTC offset.
  const day = (iso, offset) => Utilities.formatDate(
    new Date(Date.parse(iso + "T00:00:00Z") + offset * 86400000), "UTC", "yyyy-MM-dd EEE");
  for (const e of events) {
    if (!e.id) throw new Error("Missing event ID");
    // Keep existing work IDs stable and scope home IDs to the source calendar.
    const id = source.name === "Work" ? e.id : source.name + "/" + e.id;
    if (e.status === "cancelled") {
      cancelled.push("#+GCAL_CANCELLED: " + id);
      continue;
    }
    let title = (e.summary || "").replace(/[\r\n]+/g, " ").trim() || "(無題)";
    if ((source.excluded || []).includes(title)) continue;
    if (source.name === "Home") title = "[家族] " + title;
    // Avoid interpreting calendar text as an Org state, tag or active timestamp.
    title = title.replace(/</g, "＜").replace(/>/g, "＞").replace(/:$/, "：");
    if (/^(TODO|DONE|CANCELLED|IN PROGRESS|WAITING|SOMEDAY|COMMENT)( |$)/.test(title))
      title = "・" + title;
    let stamp;
    if (e.start.date) {
      const a = day(e.start.date, 0), b = day(e.end.date, -1);
      stamp = a === b ? `<${a}>` : `<${a}>--<${b}>`;
    } else {
      const start = new Date(e.start.dateTime), end = new Date(e.end.dateTime);
      const a = format(start, "yyyy-MM-dd EEE"), b = format(end, "yyyy-MM-dd EEE");
      const from = format(start, "HH:mm"), to = format(end, "HH:mm");
      stamp = a === b ? `<${a} ${from}-${to}>` : `<${a} ${from}>--<${b} ${to}>`;
    }
    rows.push({ key: stamp + e.id, text: [
      "* " + title, ":PROPERTIES:", ":GCAL_ID: " + id,
      ":GCAL_UPDATED: " + e.updated, ":END:", stamp, e.htmlLink || ""
    ].join("\n") });
  }
  rows.sort((a, b) => a.key.localeCompare(b.key));
  return ["#+GCAL_VERSION: 1", ...cancelled.sort(), ...rows.map(r => r.text)].join("\n\n") + "\n";
}
