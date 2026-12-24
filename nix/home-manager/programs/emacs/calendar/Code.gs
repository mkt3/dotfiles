// Enable the advanced Calendar service (v3). Keep the existing getEvents trigger.
function getEvents() {
  const props = PropertiesService.getScriptProperties();
  const work = props.getProperty("WORK_FOLDER_ID");
  const home = props.getProperty("HOME_FOLDER_ID");
  const family = props.getProperty("FAMILY_CALENDAR_ID");
  if (!!work === !!home) throw new Error("Set exactly one of WORK_FOLDER_ID and HOME_FOLDER_ID");
  if (home && (!family || family === "primary"))
    throw new Error("Set FAMILY_CALENDAR_ID to the shared calendar ID");
  const sources = work
    ? [{name: "Work", calendar: "primary", excluded: ["自宅", "オフィス"]}]
    : [{name: "Personal", calendar: "primary"}, {name: "Home", calendar: family}];
  const lock = LockService.getScriptLock();
  if (!lock.tryLock(1000)) return;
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
    const exports = sources.map(source => {
      const events = [];
      const params = {...options};
      do {
        const page = Calendar.Events.list(source.calendar, params);
        events.push(...(page.items || []));
        params.pageToken = page.nextPageToken;
      } while (params.pageToken);
      return [source.name + ".org", renderCalendar(events, zone, source)];
    });
    for (const [name, content] of exports) saveCalendar(folder, name, content);
  } finally {
    lock.releaseLock();
  }
}

function saveCalendar(folder, name, content) {
  const files = folder.getFilesByName(name);
  if (!files.hasNext()) {
    folder.createFile(name, content, MimeType.PLAIN_TEXT);
    return;
  }
  const file = files.next();
  if (files.hasNext()) throw new Error("Multiple files named " + name);
  if (file.getBlob().getDataAsString() !== content) file.setContent(content);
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
