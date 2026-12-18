const crypto = require("crypto");
// firebase-functions v6 exports the v2 API on the main entry point;
// this codebase uses the v1 API (functions.region(...).https.onRequest, functions.auth...).
const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();
const REGION = "us-central1";
const ALLOWED_MODES = new Set(["quiz", "millionaire", "daily", "continental"]);

function setCors(res) {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Headers", "Content-Type, Authorization");
  res.set("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
}

async function requireAuth(req, res) {
  const authHeader = req.headers.authorization || "";
  if (!authHeader.startsWith("Bearer ")) {
    res.status(401).json({error: "Unauthorized"});
    return null;
  }

  try {
    return await admin.auth().verifyIdToken(authHeader.substring(7));
  } catch (error) {
    res.status(401).json({error: "Invalid token"});
    return null;
  }
}

function numberValue(value, fallback = 0) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function intValue(value, fallback = 0) {
  return Math.trunc(numberValue(value, fallback));
}

function validateGamePayload(data) {
  const mode = String(data.mode || "");
  const score = intValue(data.score);
  const correctAnswers = intValue(data.correctAnswers);
  const totalQuestions = intValue(data.totalQuestions);
  const avgResponseTime = numberValue(data.avgResponseTime);
  const difficulty = intValue(data.difficulty, 1);

  if (!ALLOWED_MODES.has(mode)) return {error: "Invalid mode"};
  if (score < 0 || score > 1000000) return {error: "Invalid score"};
  if (totalQuestions < 1 || totalQuestions > 50) return {error: "Invalid totalQuestions"};
  if (correctAnswers < 0 || correctAnswers > totalQuestions) {
    return {error: "Invalid correctAnswers"};
  }
  if (avgResponseTime < 0 || avgResponseTime > 300) {
    return {error: "Invalid avgResponseTime"};
  }
  if (difficulty < 1 || difficulty > 3) return {error: "Invalid difficulty"};

  return {mode, score, correctAnswers, totalQuestions, avgResponseTime, difficulty};
}

function calculateLeague(totalXp) {
  if (totalXp >= 25000) return "legend";
  if (totalXp >= 10000) return "diamond";
  if (totalXp >= 5000) return "platinum";
  if (totalXp >= 2000) return "gold";
  if (totalXp >= 500) return "silver";
  return "bronze";
}

async function getRewardMultiplier() {
  const snap = await db.doc("game_config/ads").get();
  if (!snap.exists) return 1;

  const multiplier = numberValue(snap.data().rewardMultiplier, 1);
  if (multiplier <= 0 || multiplier > 10) return 1;
  return multiplier;
}

async function calculateRewards(payload) {
  let xp = 0;
  let coins = 0;

  if (payload.mode === "quiz") {
    xp = 10 * payload.correctAnswers + (payload.difficulty === 3 ? 5 : 0);
    coins = 5 * payload.correctAnswers;
  } else if (payload.mode === "millionaire") {
    xp = Math.floor(payload.score / 10);
    coins = Math.floor(payload.score / 20);
  } else if (payload.mode === "daily") {
    const factor = 1 + Math.min(payload.correctAnswers / 10, 1);
    xp = Math.floor(150 * factor);
    coins = Math.floor(75 * factor);
  } else if (payload.mode === "continental") {
    const difficultyBonus = payload.difficulty === 3 ? 10 : payload.difficulty === 2 ? 5 : 0;
    xp = 15 * payload.correctAnswers + difficultyBonus;
    coins = 8 * payload.correctAnswers;
  }

  const multiplier = await getRewardMultiplier();
  return {
    xpEarned: Math.floor(xp * multiplier),
    coinsEarned: Math.floor(coins * multiplier),
    rewardMultiplier: multiplier,
  };
}

function buildUserPatch(user, payload, rewards) {
  const previousGames = intValue(user.gamesPlayed);
  const gamesPlayed = previousGames + 1;
  const gamesWon = intValue(user.gamesWon) + (payload.correctAnswers >= payload.totalQuestions / 2 ? 1 : 0);
  const totalXp = intValue(user.totalXp) + rewards.xpEarned;
  const coins = intValue(user.coins) + rewards.coinsEarned;
  const level = Math.floor(totalXp / 200) + 1;
  const league = calculateLeague(totalXp);
  const bestScore = Math.max(intValue(user.bestScore), payload.score);
  const accuracy = payload.totalQuestions > 0
    ? (payload.correctAnswers / payload.totalQuestions) * 100
    : 0;
  const averageAccuracy =
    ((numberValue(user.averageAccuracy) * previousGames) + accuracy) / gamesPlayed;
  const averageResponseTime =
    ((numberValue(user.averageResponseTime) * previousGames) + payload.avgResponseTime) / gamesPlayed;

  return {
    totalXp,
    coins,
    gamesPlayed,
    gamesWon,
    bestScore,
    level,
    league,
    averageAccuracy,
    averageResponseTime,
    lastActiveAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
}

exports.validateGameResult = functions.region(REGION).https.onRequest(async (req, res) => {
  setCors(res);
  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "POST") return res.status(405).json({error: "Method not allowed"});

  const token = await requireAuth(req, res);
  if (!token) return null;

  const payload = validateGamePayload(req.body || {});
  if (payload.error) return res.status(400).json({error: payload.error});

  const rewards = await calculateRewards(payload);
  const userRef = db.doc(`users/${token.uid}`);
  const leaderboardRef = db.doc(`leaderboards/global/users/${token.uid}`);

  const result = await db.runTransaction(async (transaction) => {
    const userSnap = await transaction.get(userRef);
    const user = userSnap.exists ? userSnap.data() : {};
    const username = user.username || token.name || "Joueur";
    const userPatch = buildUserPatch(user, payload, rewards);

    transaction.set(userRef, {
      id: token.uid,
      username,
      // PAS de `status: "active"` ici : ça réactivait silencieusement
      // un compte banni à chaque partie (audit P0-2 / un-ban).
      createdAt: user.createdAt || admin.firestore.FieldValue.serverTimestamp(),
      ...userPatch,
    }, {merge: true});

    transaction.set(leaderboardRef, {
      uid: token.uid,
      username,
      totalXp: userPatch.totalXp,
      coins: userPatch.coins,
      level: userPatch.level,
      league: userPatch.league,
      bestScore: userPatch.bestScore,
      gamesPlayed: userPatch.gamesPlayed,
      gamesWon: userPatch.gamesWon,
      averageAccuracy: userPatch.averageAccuracy,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});

    return userPatch;
  });

  return res.status(200).json({
    success: true,
    xpEarned: rewards.xpEarned,
    coinsEarned: rewards.coinsEarned,
    rewardMultiplier: rewards.rewardMultiplier,
    newTotalXp: result.totalXp,
    newCoins: result.coins,
    newLevel: result.level,
    league: result.league,
    gamesPlayed: result.gamesPlayed,
    gamesWon: result.gamesWon,
    bestScore: result.bestScore,
    averageAccuracy: result.averageAccuracy,
    averageResponseTime: result.averageResponseTime,
  });
});

exports.submitGameSession = functions.region(REGION).https.onRequest(async (req, res) => {
  setCors(res);
  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "POST") return res.status(405).json({error: "Method not allowed"});

  const token = await requireAuth(req, res);
  if (!token) return null;

  const mode = String(req.body?.mode || "");
  const category = String(req.body?.category || "");
  const score = intValue(req.body?.score);
  const totalQuestions = intValue(req.body?.totalQuestions);
  const correctAnswers = intValue(req.body?.correctAnswers);

  if (!ALLOWED_MODES.has(mode)) return res.status(400).json({error: "Invalid mode"});
  if (score < 0 || score > 1000000) return res.status(400).json({error: "Invalid score"});
  if (totalQuestions < 0 || totalQuestions > 50) {
    return res.status(400).json({error: "Invalid totalQuestions"});
  }
  if (correctAnswers < 0 || correctAnswers > totalQuestions) {
    return res.status(400).json({error: "Invalid correctAnswers"});
  }

  const sessionRef = await db.collection("game_sessions").add({
    userId: token.uid,
    mode,
    category: category.substring(0, 120),
    score,
    totalQuestions,
    correctAnswers,
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return res.status(200).json({success: true, sessionId: sessionRef.id});
});

// ══════════════════════════════════════════════════════════════
// WALLET — le client ne peut PLUS écrire totalXp/coins directement
// (firestore.rules bloque ces champs). Ces fonctions sont, avec
// validateGameResult, les seules sources légitimes de récompenses.
// ══════════════════════════════════════════════════════════════

function utcToday() {
  return new Date().toISOString().substring(0, 10);
}

async function getDailyRewardCoins() {
  const snap = await db.doc("game_config/current").get();
  if (!snap.exists) return 50;
  const value = intValue(snap.data().dailyRewardCoins, 50);
  if (value <= 0 || value > 100000) return 50;
  return value;
}

async function getAdCoinsConfig() {
  const [rewardsSnap, adsSnap] = await Promise.all([
    db.doc("game_config/ad_rewards").get(),
    db.doc("game_config/ads").get(),
  ]);
  const base = rewardsSnap.exists ? intValue(rewardsSnap.data().coinsBonus, 0) : 0;
  const ads = adsSnap.exists ? adsSnap.data() : {};
  let multiplier = numberValue(ads.rewardMultiplier, 1);
  if (multiplier <= 0 || multiplier > 10) multiplier = 1;
  const maxPerDay = Math.min(Math.max(intValue(ads.maxRewardPerDay, 20), 1), 100);
  const cooldownSec = Math.min(Math.max(intValue(ads.rewardedCooldown, 15), 0), 3600);
  const enabled = ads.adsEnabled !== false && ads.rewardedEnabled !== false;
  return {amount: Math.floor(base * multiplier), maxPerDay, cooldownSec, enabled};
}

function walletError(res, error) {
  const msg = String(error && error.message ? error.message : error);
  if (msg === "Insufficient coins" || msg === "Cooldown" ||
      msg === "Daily limit" || msg === "Already claimed" ||
      msg === "Ads disabled" || msg === "Invalid payload") {
    return res.status(400).json({error: msg});
  }
  if (msg === "User not found") {
    return res.status(404).json({error: msg});
  }
  console.error("wallet function failed:", error);
  return res.status(500).json({error: "Internal error"});
}

// Débite des coins (achat boutique). Solde vérifié SERVEUR.
exports.spendCoins = functions.region(REGION).https.onRequest(async (req, res) => {
  setCors(res);
  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "POST") return res.status(405).json({error: "Method not allowed"});

  const token = await requireAuth(req, res);
  if (!token) return null;

  const amount = intValue(req.body?.amount);
  if (amount < 1 || amount > 1000000) {
    return res.status(400).json({error: "Invalid payload"});
  }

  try {
    const newCoins = await db.runTransaction(async (transaction) => {
      const userRef = db.doc(`users/${token.uid}`);
      const snap = await transaction.get(userRef);
      if (!snap.exists) throw new Error("User not found");
      const coins = intValue(snap.data().coins);
      if (coins < amount) throw new Error("Insufficient coins");
      const updated = coins - amount;
      transaction.update(userRef, {
        coins: updated,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return updated;
    });
    return res.status(200).json({success: true, newCoins});
  } catch (error) {
    return walletError(res, error);
  }
});

// Crédite les coins d'une rewarded ad. Montant calculé SERVEUR à partir
// de game_config (ad_rewards.coinsBonus × ads.rewardMultiplier), avec
// cooldown + quota quotidien — le client ne choisit pas le montant.
exports.grantAdCoins = functions.region(REGION).https.onRequest(async (req, res) => {
  setCors(res);
  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "POST") return res.status(405).json({error: "Method not allowed"});

  const token = await requireAuth(req, res);
  if (!token) return null;

  try {
    const cfg = await getAdCoinsConfig();
    if (!cfg.enabled || cfg.amount < 1) throw new Error("Ads disabled");

    const result = await db.runTransaction(async (transaction) => {
      const userRef = db.doc(`users/${token.uid}`);
      const snap = await transaction.get(userRef);
      if (!snap.exists) throw new Error("User not found");
      const data = snap.data();
      const now = Date.now();
      const today = utcToday();

      const lastAt = numberValue(data.lastAdGrantAt, 0);
      if (lastAt > 0 && now - lastAt < cfg.cooldownSec * 1000) {
        throw new Error("Cooldown");
      }
      const count = data.adGrantDate === today ? intValue(data.adGrantCount) : 0;
      if (count >= cfg.maxPerDay) throw new Error("Daily limit");

      const coins = intValue(data.coins) + cfg.amount;
      transaction.update(userRef, {
        coins,
        adGrantDate: today,
        adGrantCount: count + 1,
        lastAdGrantAt: now,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return {coins, earned: cfg.amount};
    });

    return res.status(200).json({
      success: true,
      coinsEarned: result.earned,
      newCoins: result.coins,
    });
  } catch (error) {
    return walletError(res, error);
  }
});

// Récompense quotidienne. Le SERVEUR lit le montant dans
// game_config/current et refuse un deuxième claim le même jour (UTC).
exports.claimDailyReward = functions.region(REGION).https.onRequest(async (req, res) => {
  setCors(res);
  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "POST") return res.status(405).json({error: "Method not allowed"});

  const token = await requireAuth(req, res);
  if (!token) return null;

  try {
    const reward = await getDailyRewardCoins();

    const result = await db.runTransaction(async (transaction) => {
      const userRef = db.doc(`users/${token.uid}`);
      const snap = await transaction.get(userRef);
      if (!snap.exists) throw new Error("User not found");
      const data = snap.data();
      const today = utcToday();
      if (data.lastDailyClaimDate === today) throw new Error("Already claimed");

      const coins = intValue(data.coins) + reward;
      transaction.update(userRef, {
        coins,
        lastDailyClaimDate: today,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return {coins, earned: reward};
    });

    return res.status(200).json({
      success: true,
      coinsEarned: result.earned,
      newCoins: result.coins,
    });
  } catch (error) {
    return walletError(res, error);
  }
});

// Migration progression invité → nouveau compte connecté. Une seule
// injection possible (uniquement si le doc serveur est encore vierge)
// et bornée, pour éviter de s'en servir comme cheat engine.
exports.migrateGuestProgress = functions.region(REGION).https.onRequest(async (req, res) => {
  setCors(res);
  if (req.method === "OPTIONS") return res.status(204).send("");
  if (req.method !== "POST") return res.status(405).json({error: "Method not allowed"});

  const token = await requireAuth(req, res);
  if (!token) return null;

  const body = req.body || {};
  const totalXp = intValue(body.totalXp);
  const coins = intValue(body.coins);
  const gamesPlayed = intValue(body.gamesPlayed);
  const gamesWon = intValue(body.gamesWon);
  const bestScore = intValue(body.bestScore);
  const averageAccuracy = numberValue(body.averageAccuracy);
  const averageResponseTime = numberValue(body.averageResponseTime);

  if (totalXp < 0 || totalXp > 100000 ||
      coins < 0 || coins > 100000 ||
      gamesPlayed < 0 || gamesPlayed > 10000 ||
      gamesWon < 0 || gamesWon > gamesPlayed ||
      bestScore < 0 || bestScore > 1000000 ||
      averageAccuracy < 0 || averageAccuracy > 100 ||
      averageResponseTime < 0 || averageResponseTime > 300) {
    return res.status(400).json({error: "Invalid payload"});
  }

  try {
    const outcome = await db.runTransaction(async (transaction) => {
      const userRef = db.doc(`users/${token.uid}`);
      const snap = await transaction.get(userRef);
      const data = snap.exists ? snap.data() : {};

      // Déjà de la progression côté serveur → on ne merge PAS, on
      // renvoie l'état serveur (la version serveur fait foi).
      const fresh = intValue(data.gamesPlayed) === 0 &&
        intValue(data.totalXp) === 0 && intValue(data.coins) === 0;

      const serverXp = intValue(data.totalXp);
      const serverCoins = intValue(data.coins);
      const serverGames = intValue(data.gamesPlayed);
      const serverWins = intValue(data.gamesWon);
      const serverBest = intValue(data.bestScore);
      const serverAcc = numberValue(data.averageAccuracy);
      const serverRt = numberValue(data.averageResponseTime);

      if (!fresh) {
        return {
          applied: false,
          totalXp: serverXp,
          coins: serverCoins,
          gamesPlayed: serverGames,
          gamesWon: serverWins,
          bestScore: serverBest,
          averageAccuracy: serverAcc,
          averageResponseTime: serverRt,
        };
      }

      const level = Math.floor(totalXp / 200) + 1;
      const league = calculateLeague(totalXp);
      const username = data.username || token.name || "Joueur";
      const now = admin.firestore.FieldValue.serverTimestamp();

      transaction.set(userRef, {
        id: token.uid,
        username,
        status: data.status || "active",
        totalXp,
        coins,
        gamesPlayed,
        gamesWon,
        bestScore,
        averageAccuracy,
        averageResponseTime,
        level,
        league,
        createdAt: data.createdAt || now,
        updatedAt: now,
        lastActiveAt: now,
      }, {merge: true});

      transaction.set(db.doc(`leaderboards/global/users/${token.uid}`), {
        uid: token.uid,
        username,
        totalXp,
        coins,
        level,
        league,
        bestScore,
        gamesPlayed,
        gamesWon,
        averageAccuracy,
        updatedAt: now,
      }, {merge: true});

      return {
        applied: true,
        totalXp,
        coins,
        gamesPlayed,
        gamesWon,
        bestScore,
        averageAccuracy,
        averageResponseTime,
      };
    });

    return res.status(200).json({
      success: true,
      applied: outcome.applied,
      xpEarned: outcome.applied ? outcome.totalXp : 0,
      coinsEarned: outcome.applied ? outcome.coins : 0,
      newTotalXp: outcome.totalXp,
      newCoins: outcome.coins,
      gamesPlayed: outcome.gamesPlayed,
      gamesWon: outcome.gamesWon,
      bestScore: outcome.bestScore,
      averageAccuracy: outcome.averageAccuracy,
      averageResponseTime: outcome.averageResponseTime,
    });
  } catch (error) {
    return walletError(res, error);
  }
});

exports.getDailyChallenge = functions.region(REGION).https.onRequest(async (req, res) => {
  setCors(res);
  if (req.method === "OPTIONS") return res.status(204).send("");

  const now = new Date();
  const date = now.toISOString().substring(0, 10);
  const secret = functions.config().daily?.seed || "iq-arena-default-seed";
  const hash = crypto.createHmac("sha256", secret).update(date).digest("hex");
  const seed = parseInt(hash.substring(0, 12), 16) % 2147483647;

  return res.status(200).json({
    date,
    seed,
    questionCount: 15,
  });
});

exports.syncUserOnCreate = functions.region(REGION).auth.user().onCreate(async (user) => {
  const username = user.displayName || `Joueur_${user.uid.substring(0, 6)}`;
  const now = admin.firestore.FieldValue.serverTimestamp();
  const userData = {
    id: user.uid,
    username,
    email: user.email || "",
    totalXp: 0,
    coins: 0,
    gamesPlayed: 0,
    gamesWon: 0,
    bestScore: 0,
    averageAccuracy: 0,
    averageResponseTime: 0,
    level: 1,
    league: "bronze",
    status: "active",
    createdAt: now,
    lastActiveAt: now,
    updatedAt: now,
  };

  await db.doc(`users/${user.uid}`).set(userData, {merge: true});
  await db.doc(`leaderboards/global/users/${user.uid}`).set({
    uid: user.uid,
    username,
    level: 1,
    league: "bronze",
    totalXp: 0,
    coins: 0,
    bestScore: 0,
    gamesPlayed: 0,
    gamesWon: 0,
    averageAccuracy: 0,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});
});

exports.validateLeaderboard = functions
  .region(REGION)
  .firestore
  .document("leaderboards/global/users/{uid}")
  .onWrite(async (change, context) => {
    if (!change.after.exists) return null;

    const uid = context.params.uid;
    const after = change.after.data() || {};
    const userSnap = await db.doc(`users/${uid}`).get();
    if (!userSnap.exists) return null;

    const user = userSnap.data() || {};
    const userTotalXp = intValue(user.totalXp);
    const leaderboardTotalXp = intValue(after.totalXp);
    if (Math.abs(leaderboardTotalXp - userTotalXp) <= 10) return null;

    return change.after.ref.set({
      uid,
      username: user.username || after.username || "Joueur",
      totalXp: userTotalXp,
      coins: intValue(user.coins),
      level: intValue(user.level, Math.floor(userTotalXp / 200) + 1),
      league: user.league || calculateLeague(userTotalXp),
      bestScore: intValue(user.bestScore),
      gamesPlayed: intValue(user.gamesPlayed),
      gamesWon: intValue(user.gamesWon),
      averageAccuracy: numberValue(user.averageAccuracy),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  });

// ══════════════════════════════════════════════════════════════
// PUSH NOTIFICATIONS — triggered when a notification is created
// ══════════════════════════════════════════════════════════════

exports.sendPushNotification = functions.region(REGION)
  .firestore.document("users/{userId}/notifications/{notifId}")
  .onCreate(async (snap, context) => {
    const userId = context.params.userId;
    const notif = snap.data();

    // Docs créés par broadcastNotification: le push est déjà envoyé
    // en multicast plus bas — éviter l'envoi en double.
    if (notif.skipPush) return null;

    try {
      const userSnap = await db.doc(`users/${userId}`).get();
      if (!userSnap.exists) return null;

      const user = userSnap.data();
      const fcmToken = user.fcmToken;
      if (!fcmToken) {
        console.log(`[FCM] No token for user ${userId}`);
        return null;
      }

      const typeEmoji = {
        info: "ℹ️",
        update: "🔄",
        event: "🎉",
        warning: "⚠️",
      };

      const message = {
        token: fcmToken,
        notification: {
          title: `${typeEmoji[notif.type] || "ℹ️"} ${notif.title}`,
          body: notif.message,
        },
        data: {
          notifId: context.params.notifId,
          type: notif.type || "info",
          route: "/notifications",
        },
        android: {
          priority: "high",
          notification: {
            channelId: "iq_arena_notifications",
            priority: "high",
          },
        },
        apns: {
          payload: {
            aps: {
              badge: 1,
              sound: "default",
            },
          },
        },
      };

      const response = await admin.messaging().send(message);
      console.log(`[FCM] Push sent to ${userId}: ${response}`);
      return null;
    } catch (error) {
      console.error(`[FCM] Error sending push to ${userId}:`, error.message);
      return null;
    }
  });

// --------------------------------------------------------------
// BROADCAST � notifications auto quand un tournoi / evenement /
// annonce devient actif (ecriture dans users/*/notifications +
// push FCM multicast vers tous les tokens enregistres).
// --------------------------------------------------------------

async function broadcastNotification({title, message, type, route}) {
  const usersSnap = await db.collection("users").select("fcmToken").get();
  if (usersSnap.empty) {
    console.log("[BROADCAST] No users to notify");
    return null;
  }

  const notifBase = {
    title: String(title || "").substring(0, 200),
    message: String(message || "").substring(0, 500),
    type: type || "info",
    read: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    route: route || "/notifications",
    // Le push est envoy� en multicast ci-dessous: skipPush emp�che
    // le d�clenchement en double via sendPushNotification.
    skipPush: true,
  };

  // 1. Cloche in-app: un document de notification par utilisateur (lots de 500)
  let batch = db.batch();
  let pending = 0;
  for (const userDoc of usersSnap.docs) {
    batch.set(userDoc.ref.collection("notifications").doc(), notifBase);
    pending++;
    if (pending >= 500) {
      await batch.commit();
      batch = db.batch();
      pending = 0;
    }
  }
  if (pending > 0) await batch.commit();

  // 2. Push FCM multicast vers les utilisateurs ayant un token (paquets de 500)
  const tokens = usersSnap.docs
    .map((d) => d.data().fcmToken)
    .filter((t) => typeof t === "string" && t.length > 0);

  const push = {
    notification: {title: notifBase.title, body: notifBase.message},
    data: {type: notifBase.type, route: notifBase.route, broadcast: "true"},
    android: {
      priority: "high",
      notification: {channelId: "iq_arena_notifications", priority: "high"},
    },
    apns: {payload: {aps: {sound: "default"}}},
  };

  let sent = 0;
  for (let i = 0; i < tokens.length; i += 500) {
    const chunk = tokens.slice(i, i + 500);
    try {
      const res = await admin.messaging().sendEachForMulticast({...push, tokens: chunk});
      sent += res.successCount;
      if (res.failureCount > 0) {
        console.warn(`[BROADCAST] ${res.failureCount} pushes failed (tokens invalides/expir�s)`);
      }
    } catch (error) {
      console.error("[BROADCAST] erreur multicast:", error.message);
    }
  }

  console.log(`[BROADCAST] ${usersSnap.size} entr�es cloche, ${sent}/${tokens.length} pushes envoy�s`);
  return null;
}

function transitionedToLive(before, after, key, liveValues) {
  const afterLive = liveValues.includes(after[key]);
  if (!afterLive) return false;
  const beforeLive = before != null && liveValues.includes(before[key]);
  return !beforeLive;
}

// Tournoi: notifie quand il passe en actif (cr�� actif, ou draft ? actif).
exports.onTournamentLive = functions.region(REGION)
  .firestore.document("tournaments/{id}")
  .onWrite(async (change) => {
    if (!change.after.exists) return null;
    const after = change.after.data() || {};
    const before = change.before.exists ? change.before.data() : null;
    if (!transitionedToLive(before, after, "status", ["active", "published", "upcoming"])) {
      return null;
    }

    const name = String(after.name || "Tournoi").substring(0, 120);
    const description = String(after.description || "").trim() ||
      "Rejoignez-le maintenant et tentez de gravir le classement !";
    try {
      await broadcastNotification({
        title: `Nouveau tournoi : ${name}`,
        message: description,
        type: "event",
        route: "/tournaments",
      });
    } catch (error) {
      console.error("[BROADCAST] tournament error:", error.message);
    }
    return null;
  });

// �v�nement: notifie quand il est cr��/mis en enabled: true.
exports.onEventLive = functions.region(REGION)
  .firestore.document("events/{id}")
  .onWrite(async (change) => {
    if (!change.after.exists) return null;
    const after = change.after.data() || {};
    const before = change.before.exists ? change.before.data() : null;
    if (!transitionedToLive(before, after, "enabled", [true])) return null;

    const title = String(after.title || "�v�nement").substring(0, 120);
    const description = String(after.description || "").trim() ||
      "D�couvrez le nouvel �v�nement !";
    try {
      await broadcastNotification({
        title: `�v�nement : ${title}`,
        message: description,
        type: "event",
        route: "/home",
      });
    } catch (error) {
      console.error("[BROADCAST] event error:", error.message);
    }
    return null;
  });

// Annonce: notifie quand elle est cr��e/mise en enabled: true.
exports.onAnnouncementLive = functions.region(REGION)
  .firestore.document("announcements/{id}")
  .onWrite(async (change) => {
    if (!change.after.exists) return null;
    const after = change.after.data() || {};
    const before = change.before.exists ? change.before.data() : null;
    if (!transitionedToLive(before, after, "enabled", [true])) return null;

    const title = String(after.title || "Annonce").substring(0, 120);
    const message = String(after.message || "").trim() ||
      "Consultez la nouvelle annonce dans l'application.";
    try {
      await broadcastNotification({
        title: `Annonce : ${title}`,
        message,
        type: "info",
        route: "/notifications",
      });
    } catch (error) {
      console.error("[BROADCAST] announcement error:", error.message);
    }
    return null;
  });

/* ═══════════════════════════════════════════════════════════════════
   VÉRIFICATION EMAIL PAR CODE + EMAIL DE BIENVENUE
   - sendVerificationEmail : génère un code 6 chiffres, l'enregistre
     dans email_verification_codes/{uid} et envoie l'email thématisé.
   - verifyEmailCode       : valide le code, marque emailVerified=true
     dans Firebase Auth puis envoie l'email de bienvenue.
   Config (functions/.env) :
     EMAIL_PROVIDER = sendgrid | resend
     EMAIL_API_KEY  = clé API
     EMAIL_FROM     = "IQ Crown <no-reply@votre-domaine.com>"
     EMAIL_LOGO_URL = URL publique du logo (optionnel)
   ═══════════════════════════════════════════════════════════════════ */

const fs = require("fs");
const path = require("path");

const CODE_TTL_MS = 10 * 60 * 1000;      // code valable 10 minutes
const RESEND_COOLDOWN_MS = 60 * 1000;    // 60 s entre deux envois
const MAX_ATTEMPTS = 5;

function emailConfig() {
  let cfg = {};
  try {
    cfg = (functions.config() && functions.config().email) || {};
  } catch (e) {
    // functions.config() indisponible : on s'appuie sur les variables .env
  }
  return {
    provider: (process.env.EMAIL_PROVIDER || cfg.provider || "sendgrid").toLowerCase(),
    apiKey: process.env.EMAIL_API_KEY || cfg.apiKey || "",
    from: process.env.EMAIL_FROM || cfg.from || "IQ Crown <no-reply@iqcrown.app>",
    logoUrl: process.env.EMAIL_LOGO_URL || cfg.logoUrl || "",
  };
}

function logoBlock(logoUrl) {
  if (logoUrl) {
    return `<img src="${logoUrl}" alt="IQ Crown" width="72" height="72" style="display:block;margin:0 auto;border-radius:16px;">`;
  }
  return `<div style="font-size:56px;line-height:1;">&#128081;</div>`;
}

function renderTemplate(name, vars) {
  const file = path.join(__dirname, "templates", name);
  let html = fs.readFileSync(file, "utf8");
  for (const [key, value] of Object.entries(vars)) {
    html = html.split(`{{${key}}}`).join(String(value));
  }
  return html;
}

async function sendEmail({to, subject, html}) {
  const cfg = emailConfig();
  if (!cfg.apiKey) {
    throw new Error("EMAIL_API_KEY manquant (voir functions/.env)");
  }

  if (cfg.provider === "resend") {
    const resp = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${cfg.apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({from: cfg.from, to: [to], subject, html}),
    });
    if (!resp.ok) {
      throw new Error(`Resend ${resp.status}: ${await resp.text()}`);
    }
    return;
  }

  // SendGrid (défaut)
  const resp = await fetch("https://api.sendgrid.com/v3/mail/send", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${cfg.apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      personalizations: [{to: [{email: to}]}],
      from: {email: cfg.from.replace(/^.*<(.+)>.*$/, "$1"), name: "IQ Crown"},
      subject,
      content: [{type: "text/html", value: html}],
    }),
  });
  if (!resp.ok) {
    throw new Error(`SendGrid ${resp.status}: ${await resp.text()}`);
  }
}

function generateCode() {
  return String(crypto.randomInt(100000, 1000000));
}

// ── Envoi du code de vérification ──────────────────────────────────
exports.sendVerificationEmail = functions.region(REGION)
  .https.onRequest(async (req, res) => {
    setCors(res);
    if (req.method === "OPTIONS") return res.status(204).send("");

    const decoded = await requireAuth(req, res);
    if (!decoded) return;

    const email = decoded.email;
    if (!email) {
      return res.status(400).json({error: "Compte sans email"});
    }
    if (decoded.email_verified) {
      return res.status(200).json({alreadyVerified: true});
    }

    const ref = db.doc(`email_verification_codes/${decoded.uid}`);
    const snap = await ref.get();
    const now = Date.now();

    if (snap.exists) {
      const data = snap.data() || {};
      const lastSent = Number(data.lastSentAt || 0);
      if (now - lastSent < RESEND_COOLDOWN_MS) {
        const wait = Math.ceil((RESEND_COOLDOWN_MS - (now - lastSent)) / 1000);
        return res.status(429).json({error: `Patientez ${wait}s avant de renvoyer.`});
      }
    }

    const code = generateCode();
    await ref.set({
      code,
      email,
      attempts: 0,
      expiresAt: now + CODE_TTL_MS,
      lastSentAt: now,
      createdAt: now,
    }, {merge: true});

    const name = decoded.name || "Joueur";
    const html = renderTemplate("verification.html", {
      NAME: name,
      CODE: code,
      EXPIRES_MINUTES: 10,
      LOGO_BLOCK: logoBlock(emailConfig().logoUrl),
    });

    try {
      await sendEmail({to: email, subject: "Vérifiez votre email — IQ Crown", html});
      return res.status(200).json({ok: true, expiresInSeconds: 600});
    } catch (error) {
      console.error("[EMAIL] send error:", error.message);
      return res.status(500).json({error: "Envoi de l'email impossible. Réessayez plus tard."});
    }
  });

// ── Vérification du code + email de bienvenue ─────────────────────
exports.verifyEmailCode = functions.region(REGION)
  .https.onRequest(async (req, res) => {
    setCors(res);
    if (req.method === "OPTIONS") return res.status(204).send("");

    const decoded = await requireAuth(req, res);
    if (!decoded) return;

    if (decoded.email_verified) {
      return res.status(200).json({ok: true, alreadyVerified: true});
    }

    const provided = String((req.body && req.body.code) || "").replace(/\s/g, "");
    if (!/^\d{6}$/.test(provided)) {
      return res.status(400).json({error: "Code invalide (6 chiffres attendus)."});
    }

    const ref = db.doc(`email_verification_codes/${decoded.uid}`);
    const snap = await ref.get();
    if (!snap.exists) {
      return res.status(400).json({error: "Aucun code en cours. Demandez-en un nouveau."});
    }

    const data = snap.data() || {};
    const now = Date.now();
    const attempts = Number(data.attempts || 0);

    if (now > Number(data.expiresAt || 0)) {
      await ref.delete().catch(() => {});
      return res.status(400).json({error: "Code expiré. Demandez un nouveau code."});
    }
    if (attempts >= MAX_ATTEMPTS) {
      await ref.delete().catch(() => {});
      return res.status(429).json({error: "Trop de tentatives. Demandez un nouveau code."});
    }

    const expected = String(data.code || "");
    const match = expected.length === 6 && provided === expected;
    if (!match) {
      await ref.update({attempts: attempts + 1});
      const left = MAX_ATTEMPTS - attempts - 1;
      return res.status(400).json({
        error: left > 0 ? `Code incorrect. ${left} tentative(s) restante(s).` : "Trop de tentatives. Demandez un nouveau code.",
      });
    }

    // Code correct → marque l'email comme vérifié dans Firebase Auth
    try {
      await admin.auth().updateUser(decoded.uid, {emailVerified: true});
    } catch (error) {
      console.error("[EMAIL] updateUser error:", error.message);
      return res.status(500).json({error: "Impossible de finaliser la vérification."});
    }

    await ref.delete().catch(() => {});

    // Email de bienvenue officiel
    const name = decoded.name || "Joueur";
    const html = renderTemplate("welcome.html", {
      NAME: name,
      LOGO_BLOCK: logoBlock(emailConfig().logoUrl),
    });
    try {
      await sendEmail({
        to: decoded.email,
        subject: "Bienvenue sur IQ Crown 🎉 Votre compte est activé",
        html,
      });
    } catch (error) {
      // Non bloquant : la vérification a déjà réussi
      console.error("[EMAIL] welcome error:", error.message);
    }

    return res.status(200).json({ok: true, emailVerified: true});
  });

// ════════════════════════════════════════════════════════════════
// SUPPRESSION DE COMPTE — exigence Google Play (in-app deletion)
// purgeUserData(uid): toutes les données Firestore du joueur puis
// le compte Firebase Auth. Utilisé par deleteAccount (le joueur)
// et adminDeleteUser (back-office, super admin).
// ════════════════════════════════════════════════════════════════
async function purgeUserData(uid) {
  const errors = [];

  async function safeDelete(ref, label) {
    try {
      await ref.delete();
    } catch (error) {
      errors.push(`${label}: ${error.message}`);
      console.error(`[DELETE] ${label} failed:`, error.message);
    }
  }

  async function safeQueryDelete(query, label) {
    try {
      const snap = await query.get();
      const refs = snap.docs.map((d) => d.ref);
      // Firestore batch: 500 ops max par appel.
      for (let i = 0; i < refs.length; i += 400) {
        const batch = db.batch();
        refs.slice(i, i + 400).forEach((ref) => batch.delete(ref));
        await batch.commit();
      }
      return refs.length;
    } catch (error) {
      errors.push(`${label}: ${error.message}`);
      console.error(`[DELETE] ${label} failed:`, error.message);
      return 0;
    }
  }

  // 1. Sous-collection notifications du joueur.
  await safeQueryDelete(db.collection(`users/${uid}/notifications`), "notifications");

  // 2. Document principal joueur.
  await safeDelete(db.doc(`users/${uid}`), "users");

  // 3. Leaderboards (doc id = uid dans chaque lid).
  const boards = await db.collection("leaderboards").listDocuments();
  for (const board of boards) {
    await safeDelete(board.collection("users").doc(uid), "leaderboard");
  }

  // 4. Collections interrogées par champ.
  await safeQueryDelete(
    db.collection("tournament_participants").where("userId", "==", uid),
    "tournament_participants",
  );
  await safeQueryDelete(
    db.collection("ad_reward_logs").where("uid", "==", uid),
    "ad_reward_logs",
  );
  await safeQueryDelete(
    db.collection("game_sessions").where("userId", "==", uid),
    "game_sessions",
  );
  await safeQueryDelete(
    db.collection("tournament_activity").where("uid", "==", uid),
    "tournament_activity",
  );

  // 5. Code de vérification email.
  await safeDelete(db.doc(`email_verification_codes/${uid}`), "email_verification_codes");

  // 6. Compte Auth (en dernier: si ça échoue, les données sont déjà
  // purgées et l'utilisateur peut réessayer).
  try {
    await admin.auth().deleteUser(uid);
  } catch (error) {
    if (error.code !== "auth/user-not-found") {
      errors.push(`auth: ${error.message}`);
    }
  }

  return errors;
}

// ── Suppression par le joueur lui-même (app) ───────────────────
exports.deleteAccount = functions.region(REGION)
  .https.onRequest(async (req, res) => {
    setCors(res);
    if (req.method === "OPTIONS") return res.status(204).send("");

    const decoded = await requireAuth(req, res);
    if (!decoded) return;

    try {
      const errors = await purgeUserData(decoded.uid);
      if (errors.length > 0) {
        return res.status(500).json({
          error: "Suppression incomplète. Réessayez dans un instant.",
          details: errors,
        });
      }
      return res.status(200).json({ok: true});
    } catch (error) {
      console.error("[DELETE] deleteAccount error:", error);
      return res.status(500).json({error: "Suppression impossible. Réessayez plus tard."});
    }
  });

// ── Suppression par un admin (back-office) ─────────────────────
exports.adminDeleteUser = functions.region(REGION)
  .https.onRequest(async (req, res) => {
    setCors(res);
    if (req.method === "OPTIONS") return res.status(204).send("");

    const decoded = await requireAuth(req, res);
    if (!decoded) return;

    // Réservé aux admins (doc admins/{uid} présent).
    const adminSnap = await db.doc(`admins/${decoded.uid}`).get();
    if (!adminSnap.exists) {
      return res.status(403).json({error: "Accès refusé"});
    }

    const targetUid = String((req.body && req.body.uid) || "");
    if (!targetUid || targetUid === decoded.uid) {
      return res.status(400).json({error: "UID invalide"});
    }

    try {
      const errors = await purgeUserData(targetUid);

      // Journal d'audit.
      await db.collection("audit_logs").add({
        action: "delete_user",
        targetUid,
        actorUid: decoded.uid,
        actorEmail: decoded.email || "",
        createdAt: new Date().toISOString(),
        partialErrors: errors,
      });

      if (errors.length > 0) {
        return res.status(500).json({
          error: "Suppression incomplète. Réessayez dans un instant.",
          details: errors,
        });
      }
      return res.status(200).json({ok: true});
    } catch (error) {
      console.error("[DELETE] adminDeleteUser error:", error);
      return res.status(500).json({error: "Suppression impossible. Réessayez plus tard."});
    }
  });
