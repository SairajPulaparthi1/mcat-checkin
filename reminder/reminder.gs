/**
 * Daily Orbit: two reminder emails a day with the check-in links.
 *   about  8:30 AM  morning check-in (wake-up, routine, today's objectives)
 *   about 10:00 PM  night reflection
 * Runs in Google Apps Script (script.google.com) and sends from your Gmail.
 *
 * Setup:
 *  1. Put their email address in TO below.
 *  2. Choose the setup function in the toolbar and click Run. Approve the Gmail permission if asked.
 *     This schedules both emails and replaces any older schedule. It doesn't send anything right away.
 *  To send one now as a test, choose sendMorning or sendNight and click Run.
 */

const TO = "THEIR_EMAIL_HERE";                 // <- the person's email
const LINK = "https://sairajpulaparthi1.github.io/mcat-checkin/";
// Times are in this project's time zone (Project Settings). Google may send up to 15 minutes early or late.
const MORNING = [8, 30], NIGHT = [22, 0];

function setup() {
  checkAddress();
  stop();
  schedule("sendMorning", MORNING);
  schedule("sendNight", NIGHT);
  Logger.log("Scheduled for %s at about 8:30 AM and 10:00 PM (%s).", TO, Session.getScriptTimeZone());
}

function schedule(name, time) {
  ScriptApp.newTrigger(name).timeBased().everyDays(1).atHour(time[0]).nearMinute(time[1]).create();
}

function stop() {
  ScriptApp.getProjectTriggers().forEach(t => ScriptApp.deleteTrigger(t));
  Logger.log("Old reminders cleared.");
}

function checkAddress() {
  if (!TO.includes("@")) throw new Error("Put their email address in TO first.");
}

function sendMorning() {
  send({
    subject: String.fromCodePoint(0x1F31E) + " Good morning! What are today's objectives?",
    title: "Good morning, future doctor!",
    text: "How did your morning start, where are you studying, and what do you want to get done today? Take your photo, then submit.",
    button: "Open morning check-in",
    link: LINK + "?form=morning",
  });
}

function sendNight() {
  send({
    subject: String.fromCodePoint(0x1F319) + " Time to look back on your day",
    title: "Good evening, future doctor!",
    text: "Did you complete today's objectives? Tell us how the day went. No photo needed tonight.",
    button: "Open night reflection",
    link: LINK + "?form=night",
  });
}

function send(m) {
  checkAddress();
  const today = Utilities.formatDate(new Date(), Session.getScriptTimeZone(), "EEEE, MMMM d");
  const html =
    '<div style="font-family:-apple-system,Segoe UI,sans-serif;max-width:520px;margin:auto;padding:28px;' +
    'border-radius:16px;color:#eef0fb;background:#0b1030;background-image:linear-gradient(180deg,#060a1f,#141a3d)">' +
    '<div style="color:#5eead4;font-size:12px;font-weight:700;letter-spacing:.1em">&#127769; DAILY ORBIT &middot; MCAT PREP &#129658;</div>' +
    '<h2 style="margin:8px 0 4px;color:#f3edd7">' + m.title + '</h2>' +
    '<p style="color:#9aa3c7;margin:0 0 18px">' + today + '</p>' +
    '<p style="color:#eef0fb;line-height:1.5">' + m.text + '</p>' +
    '<p style="margin:24px 0"><a href="' + m.link + '" style="background:#5eead4;color:#04201c;text-decoration:none;' +
    'font-weight:700;padding:14px 22px;border-radius:12px;display:inline-block">' + m.button + ' &rarr;</a></p>' +
    '<p style="color:#9aa3c7;font-size:13px">Use Chrome on the same laptop morning and night, so your objectives carry over.</p></div>';
  GmailApp.sendEmail(TO, m.subject, m.title + " " + m.text + "\n" + m.link, { htmlBody: html, name: "Daily Orbit" });
}
