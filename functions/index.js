// ✅ Firebase + Kakao 정식 연동용 index.js
const functions = require("firebase-functions");
const admin = require("firebase-admin");
const axios = require("axios");

admin.initializeApp();

// 🔹 Kakao REST API 키 입력
const KAKAO_REST_API_KEY = "1374faf32008733d18710ff99bb5559a";

// 🔹 Kakao AccessToken → Firebase CustomToken 변환
exports.kakaoAuth = functions.https.onRequest(async (req, res) => {
  const accessToken = req.body.accessToken;

  if (!accessToken) {
    return res.status(400).json({ error: "Missing access token" });
  }

  try {
    // ✅ Kakao 사용자 정보 요청
    const kakaoResponse = await axios.get("https://kapi.kakao.com/v2/user/me", {
      headers: { Authorization: `Bearer ${accessToken}` },
    });

    const kakaoUser = kakaoResponse.data;
    const kakaoUid = `kakao_${kakaoUser.id}`;
    const kakaoEmail = kakaoUser.kakao_account?.email || `${kakaoUser.id}@kakao.user`;
    const kakaoNickname = kakaoUser.kakao_account?.profile?.nickname || "카카오 사용자";

    // ✅ Firebase 사용자 생성/갱신
    await admin.auth().updateUser(kakaoUid, {
      email: kakaoEmail,
      displayName: kakaoNickname,
    }).catch(async (error) => {
      if (error.code === "auth/user-not-found") {
        await admin.auth().createUser({
          uid: kakaoUid,
          email: kakaoEmail,
          displayName: kakaoNickname,
        });
      } else throw error;
    });

    // ✅ Firebase용 Custom Token 발급
    const customToken = await admin.auth().createCustomToken(kakaoUid);

    return res.status(200).json({ token: customToken });
  } catch (error) {
    console.error("🔥 Kakao Auth Error:", error.response?.data || error.message);
    return res.status(500).json({
      error: "Failed to verify Kakao token",
      details: error.response?.data || error.message,
    });
  }
});
