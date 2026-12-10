/**
 * Daily Orbit: 8:30 AM reminder email with the check-in link.
 * Runs in Google Apps Script (script.google.com) and sends from your Gmail.
 *
 * Setup:
 *  1. Put their email address in TO below.
 *  2. Choose the setup function in the toolbar and click Run. Approve the Gmail permission.
 *     This sends one test reminder now and schedules it for every day at about 8:30 AM.
 */

const TO = "THEIR_EMAIL_HERE";                 // <- the person's email
const LINK = "https://sairajpulaparthi1.github.io/mcat-checkin/";
const HOUR = 8, MINUTE = 30;                   // 8:30 AM in your Google account's time zone

function setup() {
  if (!TO.includes("@") || TO === "THEIR_EMAIL_HERE") throw new Error("Put their email address in TO first.");
  ScriptApp.getProjectTriggers().forEach(t => ScriptApp.deleteTrigger(t));   // no duplicates if run twice
  ScriptApp.newTrigger("sendReminder").timeBased().everyDays(1).atHour(HOUR).nearMinute(MINUTE).create();
  sendReminder();
  Logger.log("Scheduled daily at about %s:%s (%s). Test reminder sent to %s.",
             HOUR, MINUTE, Session.getScriptTimeZone(), TO);
}

function stop() {
  ScriptApp.getProjectTriggers().forEach(t => ScriptApp.deleteTrigger(t));
  Logger.log("Daily reminder stopped.");
}

function sendReminder() {
  const moon = String.fromCodePoint(0x1F319), steth = String.fromCodePoint(0x1FA7A);
  const today = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "EEEE, MMMM d");
  const html =
    '<div style="font-family:-apple-system,Segoe UI,sans-serif;max-width:520px;margin:auto;padding:28px;' +
    'border-radius:16px;color:#eef0fb;background:#0b1030;background-image:linear-gradient(180deg,#060a1f,#141a3d)">' +
    '<div style="color:#5eead4;font-size:12px;font-weight:700;letter-spacing:.1em">&#127769; DAILY ORBIT &middot; MCAT PREP &#129658;</div>' +
    '<h2 style="margin:8px 0 4px;color:#f3edd7">Good morning, future doctor!</h2>' +
    '<p style="color:#9aa3c7;margin:0 0 18px">' + today + '</p>' +
    '<p style="color:#eef0fb;line-height:1.5">Here\'s today\'s orbit. Keep the page open, tick things off as you go, ' +
    'and don\'t forget your photo before you submit.</p>' +
    '<p style="margin:24px 0"><a href="' + LINK + '" style="background:#5eead4;color:#04201c;text-decoration:none;' +
    'font-weight:700;padding:14px 22px;border-radius:12px;display:inline-block">Open today\'s check-in &rarr;</a></p>' +
    '<p style="color:#9aa3c7;font-size:13px">Open it in Chrome on your laptop. One phase at a time &#127765;</p></div>';

  GmailApp.sendEmail(TO, moon + " Today's Daily Orbit check-in " + steth,
    "Good morning! Here's today's check-in: " + LINK + "\nDon't forget your photo before you submit.",
    { htmlBody: html, name: "Daily Orbit" });
}
