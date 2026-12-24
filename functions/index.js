const crypto = require("node:crypto");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { defineSecret, defineString } = require("firebase-functions/params");
const { HttpsError, onCall } = require("firebase-functions/v2/https");
const { RtcRole, RtcTokenBuilder } = require("agora-token");

initializeApp();

const agoraAppId = defineString("AGORA_APP_ID");
const agoraAppCertificate = defineSecret("AGORA_APP_CERTIFICATE");

function uidForFirebaseUser(uid) {
  const hash = crypto.createHash("sha256").update(uid).digest();
  return hash.readUInt32BE(0) & 0x7fffffff || 1;
}

exports.generateAgoraToken = onCall(
  { secrets: [agoraAppCertificate] },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "تسجيل الدخول مطلوب للمكالمة.");
    }

    const peerUid = request.data?.peerUid;
    if (
      typeof peerUid !== "string" ||
      peerUid.length < 1 ||
      peerUid.length > 128 ||
      peerUid === request.auth.uid
    ) {
      throw new HttpsError("invalid-argument", "المستخدم المطلوب للمكالمة غير صالح.");
    }

    const firestore = getFirestore();
    const peer = await firestore.collection("users").doc(peerUid).get();
    if (!peer.exists) {
      throw new HttpsError("not-found", "المستخدم المطلوب غير مسجل في sirapp.");
    }

    const participants = [request.auth.uid, peerUid].sort();
    const channelName = `call_${crypto
      .createHash("sha256")
      .update(participants.join(":"))
      .digest("hex")
      .slice(0, 40)}`;
    const uid = uidForFirebaseUser(request.auth.uid);
    const expiresAt = Math.floor(Date.now() / 1000) + 60 * 60;

    const token = RtcTokenBuilder.buildTokenWithUid(
      agoraAppId.value(),
      agoraAppCertificate.value(),
      channelName,
      uid,
      RtcRole.PUBLISHER,
      60 * 60,
      60 * 60,
    );

    return { token, channelName, uid, expiresAt };
  },
);
