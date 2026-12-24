const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");

const props = {HOME_FOLDER_ID: "folder", FAMILY_CALENDAR_ID: "family"};
const files = new Map();
const logs = [];
let writes = 0;
const folder = {
  getFilesByName(name) {
    const matches = files.has(name) ? [files.get(name)] : [];
    return {hasNext: () => matches.length > 0, next: () => matches.pop()};
  },
  createFile(name, text) {
    writes++;
    files.set(name, {
      getBlob: () => ({getDataAsString: () => text}),
      setContent(value) { writes++; text = value; }
    });
  }
};
const event = {id: "same", summary: "予定", updated: "2026-12-24T00:00:00Z",
  start: {date: "2026-12-24"}, end: {date: "2026-12-25"}};
const context = {
  PropertiesService: {getScriptProperties: () => ({getProperty: key => props[key]})},
  Calendar: {
    Calendars: {get: id => ({id: id === "primary" ? "me" : id})},
    Events: {list: (id, params) => params.pageToken
      ? {items: [{id: "old", status: "cancelled"}]}
      : {items: [event], nextPageToken: "next"}}
  },
  DriveApp: {getFolderById: () => folder},
  LockService: {getScriptLock: () => ({tryLock: () => true, releaseLock() {}})},
  Session: {getScriptTimeZone: () => "Asia/Tokyo"},
  MimeType: {PLAIN_TEXT: "text/plain"},
  Utilities: {formatDate: date => date.toISOString().slice(0, 10)},
  console: {log: message => logs.push(message)}
};
vm.runInNewContext(fs.readFileSync(__dirname + "/Code.gs", "utf8"), context);
context.previewEvents();
assert.equal(writes, 0);
assert.deepEqual(logs, ["Personal", "Home"].map(name =>
  name + ".org: events=1, cancelled=1, create"));
context.getEvents();
context.getEvents();
assert.equal(writes, 2);
const read = name => files.get(name + ".org").getBlob().getDataAsString();
assert.match(read("Personal"), /GCAL_ID: Personal\/same/);
assert.match(read("Home"), /\[家族\] 予定/);
assert.match(read("Home"), /GCAL_CANCELLED: Home\/old/);
props.FAMILY_CALENDAR_ID = "me";
assert.throws(context.getEvents, /must differ/);
props.FAMILY_CALENDAR_ID = "family";
event.summary = "変更";
const lookup = folder.getFilesByName;
folder.getFilesByName = name => name === "Home.org"
  ? {hasNext: () => true, next: () => ({})} : lookup(name);
assert.throws(context.getEvents, /Multiple files/);
assert.equal(writes, 2);
folder.getFilesByName = lookup;
delete props.HOME_FOLDER_ID;
props.WORK_FOLDER_ID = "work";
context.getEvents();
assert.match(read("Work"), /GCAL_ID: same\n/);
