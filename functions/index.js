// functions/index.js
// Deploy: firebase deploy --only functions

const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

const db = admin.firestore();

/**
 * Cloud Function: Auto-expire bookings after the slot has passed
 * Runs every hour via a scheduled function (cron)
 */
exports.expireCompletedBookings = functions.pubsub
  .schedule("every 60 minutes")
  .onRun(async () => {
    const now = admin.firestore.Timestamp.now();
    const snap = await db
      .collection("bookings")
      .where("status", "==", "confirmed")
      .where("bookingDate", "<", now)
      .limit(200)
      .get();

    if (snap.empty) return null;

    const batch = db.batch();
    snap.docs.forEach((doc) => {
      batch.update(doc.ref, { status: "completed" });
    });

    await batch.commit();
    console.log(`Expired ${snap.size} bookings.`);
    return null;
  });

/**
 * Cloud Function: Send FCM push notification on new booking
 */
exports.onBookingCreated = functions.firestore
  .document("bookings/{bookingId}")
  .onCreate(async (snap, context) => {
    const booking = snap.data();
    const userRef = db.collection("users").doc(booking.userId);
    const userDoc = await userRef.get();
    const fcmToken = userDoc.data()?.fcmToken;

    if (!fcmToken) return null;

    const message = {
      token: fcmToken,
      notification: {
        title: "✅ Booking Confirmed!",
        body: `${booking.facilityName} — ${booking.timeSlot}`,
      },
      data: {
        type: "booking_confirmed",
        bookingId: context.params.bookingId,
        facilityId: booking.facilityId,
      },
    };

    await admin.messaging().send(message);
    console.log(`Notification sent to user ${booking.userId}`);
    return null;
  });

/**
 * Cloud Function: Send reminder 1 hour before booking
 * Triggered by a time-based event (you can use Cloud Tasks for this in production)
 */
exports.sendBookingReminder = functions.pubsub
  .schedule("every 30 minutes")
  .onRun(async () => {
    const now = new Date();
    const oneHourLater = new Date(now.getTime() + 60 * 60 * 1000);
    const twoHoursLater = new Date(now.getTime() + 2 * 60 * 60 * 1000);

    const snap = await db
      .collection("bookings")
      .where("status", "==", "confirmed")
      .where(
        "bookingDate",
        ">=",
        admin.firestore.Timestamp.fromDate(oneHourLater)
      )
      .where(
        "bookingDate",
        "<",
        admin.firestore.Timestamp.fromDate(twoHoursLater)
      )
      .get();

    if (snap.empty) return null;

    for (const doc of snap.docs) {
      const booking = doc.data();
      const userDoc = await db.collection("users").doc(booking.userId).get();
      const fcmToken = userDoc.data()?.fcmToken;
      if (!fcmToken) continue;

      await admin.messaging().send({
        token: fcmToken,
        notification: {
          title: "⏰ Reminder: Booking in 1 hour",
          body: `${booking.facilityName} at ${booking.timeSlot}`,
        },
      });
    }

    return null;
  });

/**
 * Cloud Function: Clean up slot locks for expired bookings
 */
exports.cleanupExpiredSlotLocks = functions.pubsub
  .schedule("every 24 hours")
  .onRun(async () => {
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    const dateKey = yesterday.toISOString().split("T")[0];

    const snap = await db
      .collection("slot_locks")
      .where("date", "<=", dateKey)
      .limit(500)
      .get();

    if (snap.empty) return null;

    const batch = db.batch();
    snap.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();

    console.log(`Cleaned up ${snap.size} expired slot locks.`);
    return null;
  });

/**
 * Cloud Function: no-show detection — mark as noShow if 30 mins passed without check-in
 * (Useful if you implement QR scanning check-in at facilities)
 */
exports.detectNoShows = functions.pubsub
  .schedule("every 30 minutes")
  .onRun(async () => {
    const thirtyMinsAgo = new Date(Date.now() - 30 * 60 * 1000);
    const snap = await db
      .collection("bookings")
      .where("status", "==", "confirmed")
      .where(
        "bookingDate",
        "<",
        admin.firestore.Timestamp.fromDate(thirtyMinsAgo)
      )
      .where("checkedIn", "==", false)
      .limit(100)
      .get();

    if (snap.empty) return null;

    const batch = db.batch();
    snap.docs.forEach((doc) => {
      batch.update(doc.ref, { status: "noShow" });
    });

    await batch.commit();
    console.log(`Marked ${snap.size} bookings as no-show.`);
    return null;
  });
