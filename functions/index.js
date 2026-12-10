// OPTIONAL: sends a push notification to every phone when a new incident is posted.
// Needs the Firebase "Blaze" (pay-as-you-go) plan to deploy. The app already shows
// an in-app alert while it is open, so you can skip this for the Bincom test.
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

exports.notifyNewIncident = onDocumentCreated("incidents/{id}", async (event) => {
  const d = event.data && event.data.data();
  if (!d) return;
  const place = [d.pollingUnit, d.lga, d.state].filter(Boolean).join(", ");
  await getMessaging().send({
    topic: "incidents",
    notification: {
      title: "New incident reported",
      body: `${d.title}${place ? " - " + place : ""}`,
    },
    data: { incidentId: event.params.id, category: String(d.category || "") },
  });
});
