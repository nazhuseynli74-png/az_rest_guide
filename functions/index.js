const admin = require("firebase-admin");
const {onCall, HttpsError, onRequest} = require("firebase-functions/v2/https");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {onDocumentWritten} = require("firebase-functions/v2/firestore");
const logger = require("firebase-functions/logger");
const Stripe = require("stripe");

admin.initializeApp();

const db = admin.firestore();

const BASE32 = "0123456789bcdefghjkmnpqrstuvwxyz";

function stripeClient() {
  const secret = process.env.STRIPE_SECRET_KEY;
  if (!secret) {
    return null;
  }
  return new Stripe(secret);
}

function openAiConfig() {
  const apiKey = process.env.OPENAI_API_KEY;
  if (!apiKey) {
    return null;
  }
  return {
    apiKey,
    model: process.env.OPENAI_MODEL || "gpt-4.1-mini",
    project: process.env.OPENAI_PROJECT || "",
  };
}

function extractOpenAiText(payload) {
  if (typeof payload?.output_text === "string" && payload.output_text.trim()) {
    return payload.output_text.trim();
  }

  const output = Array.isArray(payload?.output) ? payload.output : [];
  for (const item of output) {
    const content = Array.isArray(item?.content) ? item.content : [];
    for (const entry of content) {
      if (typeof entry?.text === "string" && entry.text.trim()) {
        return entry.text.trim();
      }
    }
  }

  return "";
}

async function sendTopicNotification(topic, notification, data = {}) {
  await admin.messaging().send({
    topic,
    notification,
    data: Object.fromEntries(
      Object.entries(data).map(([key, value]) => [key, String(value)]),
    ),
  });
}

async function syncRestaurantReviewAggregates(restaurantId) {
  const reviewsSnapshot = await db
    .collection("restaurants")
    .doc(restaurantId)
    .collection("reviews")
    .get();

  let reviewCount = 0;
  let ratingSum = 0;
  let lastReviewAt = null;
  const ratingCounts = {
    1: 0,
    2: 0,
    3: 0,
    4: 0,
    5: 0,
  };

  for (const doc of reviewsSnapshot.docs) {
    const data = doc.data();
    const rating = Number(data.rating || 0);
    reviewCount += 1;
    ratingSum += rating;
    if (ratingCounts[rating] !== undefined) {
      ratingCounts[rating] += 1;
    }
    const createdAt = data.createdAt;
    if (createdAt && (!lastReviewAt || createdAt.toMillis() > lastReviewAt.toMillis())) {
      lastReviewAt = createdAt;
    }
  }

  await db.collection("restaurants").doc(restaurantId).set({
    reviewCount,
    averageRating: reviewCount === 0 ? 0 : ratingSum / reviewCount,
    rating: reviewCount === 0 ? 0 : ratingSum / reviewCount,
    ratingSum,
    ratingCounts,
    lastReviewAt: lastReviewAt || null,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});
}

function normalizeKeywordToken(value) {
  return String(value || "")
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, " ")
    .split(/\s+/)
    .map((token) => token.trim())
    .filter((token) => token.length >= 2);
}

function buildSearchKeywords(data) {
  const tokens = new Set();
  const addValue = (value) => {
    for (const token of normalizeKeywordToken(value)) {
      tokens.add(token);
    }
  };

  addValue(data.name);
  addValue(data.city);
  addValue(data.district);
  addValue(data.category);
  addValue(data.environment);
  addValue(data.description);
  addValue(data.address);
  addValue(data.priceRange);

  const menu = Array.isArray(data.menu) ? data.menu : [];
  for (const item of menu) {
    addValue(item?.name);
    addValue(item?.description);
  }

  return Array.from(tokens).sort();
}

function encodeGeohash(latitude, longitude, precision = 9) {
  if (!Number.isFinite(latitude) || !Number.isFinite(longitude)) {
    return "";
  }

  let latRange = [-90.0, 90.0];
  let lonRange = [-180.0, 180.0];
  let geohash = "";
  let isEvenBit = true;
  let bit = 0;
  let ch = 0;

  while (geohash.length < precision) {
    if (isEvenBit) {
      const mid = (lonRange[0] + lonRange[1]) / 2;
      if (longitude >= mid) {
        ch |= 1 << (4 - bit);
        lonRange[0] = mid;
      } else {
        lonRange[1] = mid;
      }
    } else {
      const mid = (latRange[0] + latRange[1]) / 2;
      if (latitude >= mid) {
        ch |= 1 << (4 - bit);
        latRange[0] = mid;
      } else {
        latRange[1] = mid;
      }
    }

    isEvenBit = !isEvenBit;
    if (bit < 4) {
      bit += 1;
    } else {
      geohash += BASE32[ch];
      bit = 0;
      ch = 0;
    }
  }

  return geohash;
}

function arraysEqual(a = [], b = []) {
  if (a.length !== b.length) {
    return false;
  }
  for (let i = 0; i < a.length; i += 1) {
    if (a[i] !== b[i]) {
      return false;
    }
  }
  return true;
}

async function requireAdmin(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required");
  }

  if (request.auth.token.admin === true) {
    return;
  }

  const userSnapshot = await db.collection("users").doc(request.auth.uid).get();
  const role = String(userSnapshot.data()?.role || "").toLowerCase();
  if (role !== "admin") {
    throw new HttpsError("permission-denied", "Admin access required");
  }
}

async function syncRestaurantSearchMetadata(restaurantId, afterData = {}) {
  const latitude = Number(
    afterData.latitude ??
      afterData.location?.latitude ??
      afterData.location?.lat,
  );
  const longitude = Number(
    afterData.longitude ??
      afterData.location?.longitude ??
      afterData.location?.lng,
  );

  const patch = {
    searchKeywords: buildSearchKeywords(afterData),
    openingHoursSummary:
      afterData.openingTime && afterData.closingTime ?
        `${afterData.openingTime}-${afterData.closingTime}` :
        "",
  };

  if (Number.isFinite(latitude) && Number.isFinite(longitude)) {
    patch.latitude = latitude;
    patch.longitude = longitude;
    patch.geohash = encodeGeohash(latitude, longitude);
  } else {
    patch.geohash = "";
  }

  const currentKeywords = Array.isArray(afterData.searchKeywords) ?
    afterData.searchKeywords :
    [];
  const currentSummary = String(afterData.openingHoursSummary || "");
  const currentGeohash = String(afterData.geohash || "");
  if (
    arraysEqual(currentKeywords, patch.searchKeywords) &&
    currentSummary === patch.openingHoursSummary &&
    currentGeohash === patch.geohash
  ) {
    return;
  }

  await db.collection("restaurants").doc(restaurantId).set(patch, {merge: true});
}

async function syncRestaurantCampaignFlags(restaurantId) {
  const campaignsSnapshot = await db
    .collection("restaurants")
    .doc(restaurantId)
    .collection("campaigns")
    .get();

  await db.collection("restaurants").doc(restaurantId).set({
    hasActiveCampaign: !campaignsSnapshot.empty,
    campaignCount: campaignsSnapshot.size,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});
}

exports.createReservationPaymentIntent = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required");
  }
  const amount = Number(request.data?.amount ?? 0);
  const restaurantId = String(request.data?.restaurantId ?? "");
  const restaurantName = String(request.data?.restaurantName ?? "");
  if (!amount || amount <= 0 || !restaurantId) {
    throw new HttpsError("invalid-argument", "Valid amount and restaurantId required");
  }

  const stripe = stripeClient();
  if (!stripe) {
    const paymentId = `demo_payment_${Date.now()}`;
    await db.collection("payments").doc(paymentId).set({
      userId: request.auth.uid,
      restaurantId,
      restaurantName,
      amount,
      currency: "AZN",
      type: "reservation_deposit",
      status: "demo_paid",
      provider: "demo",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return {
      demoMode: true,
      paymentId,
      clientSecret: "demo_client_secret",
    };
  }
  const paymentIntent = await stripe.paymentIntents.create({
    amount: Math.round(amount * 100),
    currency: "azn",
    automatic_payment_methods: {enabled: true},
    metadata: {
      type: "reservation_deposit",
      restaurantId,
      restaurantName,
      userId: request.auth.uid,
    },
  });

  await db.collection("payments").doc(paymentIntent.id).set({
    userId: request.auth.uid,
    restaurantId,
    restaurantName,
    amount,
    currency: "AZN",
    type: "reservation_deposit",
    status: "pending",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return {
    paymentId: paymentIntent.id,
    clientSecret: paymentIntent.client_secret,
  };
});

exports.purchasePromotionPack = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required");
  }
  const restaurantId = String(request.data?.restaurantId ?? "");
  const restaurantName = String(request.data?.restaurantName ?? "");
  const tier = String(request.data?.tier ?? "silver");
  const amount = tier === "gold" ? 79 : 39;
  if (!restaurantId) {
    throw new HttpsError("invalid-argument", "restaurantId required");
  }

  const stripe = stripeClient();
  if (!stripe) {
    const paymentId = `demo_promo_${Date.now()}`;
    await db.collection("promotionPayments").doc(paymentId).set({
      userId: request.auth.uid,
      restaurantId,
      restaurantName,
      tier,
      amount,
      status: "demo_paid",
      provider: "demo",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    await db.collection("restaurantMonetization").doc(restaurantId).set({
      isSponsored: true,
      tier,
      label: tier === "gold" ? "Gold sponsor" : "Sponsored",
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      provider: "demo",
    }, {merge: true});
    return {
      demoMode: true,
      paymentId,
      clientSecret: "demo_client_secret",
    };
  }
  const paymentIntent = await stripe.paymentIntents.create({
    amount: amount * 100,
    currency: "azn",
    automatic_payment_methods: {enabled: true},
    metadata: {
      type: "promotion_pack",
      restaurantId,
      restaurantName,
      tier,
      userId: request.auth.uid,
    },
  });

  await db.collection("promotionPayments").doc(paymentIntent.id).set({
    userId: request.auth.uid,
    restaurantId,
    restaurantName,
    tier,
    amount,
    status: "pending",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return {
    paymentId: paymentIntent.id,
    clientSecret: paymentIntent.client_secret,
  };
});

exports.createFoodOrderPaymentIntent = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required");
  }
  const amount = Number(request.data?.amount ?? 0);
  const restaurantId = String(request.data?.restaurantId ?? "");
  const restaurantName = String(request.data?.restaurantName ?? "");
  const itemCount = Number(request.data?.itemCount ?? 0);
  const paymentMethod = String(request.data?.paymentMethod ?? "Card");
  const items = Array.isArray(request.data?.items) ? request.data.items : [];
  if (!amount || amount <= 0 || !restaurantId || itemCount <= 0) {
    throw new HttpsError(
      "invalid-argument",
      "Valid amount, restaurantId, and itemCount are required",
    );
  }

  const sanitizedItems = items
    .slice(0, 50)
    .map((item) => ({
      name: String(item?.name ?? "").trim(),
      quantity: Number(item?.quantity ?? 0),
      price: Number(item?.price ?? 0),
    }))
    .filter((item) => item.name && item.quantity > 0);

  const stripe = stripeClient();
  if (!stripe) {
    const paymentId = `demo_food_${Date.now()}`;
    await db.collection("payments").doc(paymentId).set({
      userId: request.auth.uid,
      restaurantId,
      restaurantName,
      amount,
      currency: "AZN",
      type: "food_order",
      itemCount,
      paymentMethod,
      items: sanitizedItems,
      status: "demo_paid",
      provider: "demo",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return {
      demoMode: true,
      paymentId,
      clientSecret: "demo_client_secret",
    };
  }

  const paymentIntent = await stripe.paymentIntents.create({
    amount: Math.round(amount * 100),
    currency: "azn",
    automatic_payment_methods: {enabled: true},
    metadata: {
      type: "food_order",
      restaurantId,
      restaurantName,
      userId: request.auth.uid,
      itemCount: String(itemCount),
      paymentMethod,
    },
  });

  await db.collection("payments").doc(paymentIntent.id).set({
    userId: request.auth.uid,
    restaurantId,
    restaurantName,
    amount,
    currency: "AZN",
    type: "food_order",
    itemCount,
    paymentMethod,
    items: sanitizedItems,
    status: "pending",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return {
    paymentId: paymentIntent.id,
    clientSecret: paymentIntent.client_secret,
  };
});

exports.handleStripeWebhook = onRequest(async (request, response) => {
  try {
    const secret = process.env.STRIPE_WEBHOOK_SECRET;
    if (!secret) {
      response.status(200).json({
        received: true,
        demoMode: true,
        message: "Webhook skipped because Stripe is not configured yet.",
      });
      return;
    }
    const stripe = stripeClient();
    const signature = request.headers["stripe-signature"];
    const event = stripe.webhooks.constructEvent(request.rawBody, signature, secret);

    if (event.type === "payment_intent.succeeded") {
      const paymentIntent = event.data.object;
      const metadata = paymentIntent.metadata || {};
      const targetCollection =
        metadata.type === "promotion_pack" ? "promotionPayments" : "payments";
      await db.collection(targetCollection).doc(paymentIntent.id).set({
        status: "paid",
        stripePayload: paymentIntent,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, {merge: true});

      if (metadata.type === "promotion_pack" && metadata.restaurantId) {
        await db.collection("restaurantMonetization").doc(metadata.restaurantId).set({
          isSponsored: true,
          tier: metadata.tier || "silver",
          label: metadata.tier === "gold" ? "Gold sponsor" : "Sponsored",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true});
      }
    }

    response.json({received: true});
  } catch (error) {
    logger.error("Stripe webhook error", error);
    response.status(400).send(String(error));
  }
});

exports.syncOfflineQueue = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required");
  }
  const actions = Array.isArray(request.data?.actions) ? request.data.actions : [];
  const batch = db.batch();
  for (const action of actions) {
    const doc = db.collection("offlineQueue").doc();
    batch.set(doc, {
      userId: request.auth.uid,
      ...action,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();
  return {accepted: actions.length};
});

exports.aiChat = onCall({timeoutSeconds: 20}, async (request) => {
  const config = openAiConfig();
  if (!config) {
    throw new HttpsError("failed-precondition", "OpenAI is not configured");
  }

  const prompt = String(request.data?.prompt ?? "").trim();
  const localDraft = String(request.data?.localDraft ?? "").trim();
  const restaurantContext = Array.isArray(request.data?.restaurantContext)
    ? request.data.restaurantContext
        .map((item) => String(item ?? "").trim())
        .filter(Boolean)
        .slice(0, 24)
    : [];

  if (!prompt) {
    throw new HttpsError("invalid-argument", "prompt is required");
  }

  const response = await fetch("https://api.openai.com/v1/responses", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Authorization": `Bearer ${config.apiKey}`,
      ...(config.project ? {"OpenAI-Project": config.project} : {}),
    },
    body: JSON.stringify({
      model: config.model,
      instructions:
        "You are an AI restaurant assistant for an Azerbaijan restaurant and reservation app. " +
        "Answer in Azerbaijani. Use the provided restaurant context. " +
        "Be concise, practical, and recommendation-focused. " +
        "If the local draft already looks useful, improve it without inventing unsupported facts.",
      input: [
        {
          role: "developer",
          content: [
            {
              type: "input_text",
              text: `Restaurant context:\n${restaurantContext.join("\n")}`,
            },
          ],
        },
        {
          role: "developer",
          content: [
            {
              type: "input_text",
              text: `Local draft answer:\n${localDraft}`,
            },
          ],
        },
        {
          role: "user",
          content: [
            {
              type: "input_text",
              text: prompt.slice(0, 1200),
            },
          ],
        },
      ],
      text: {verbosity: "low"},
    }),
  });

  if (!response.ok) {
    const details = await response.text();
    logger.error("aiChat OpenAI request failed", {
      status: response.status,
      details,
    });
    throw new HttpsError("internal", "AI response could not be generated");
  }

  const payload = await response.json();
  const text = extractOpenAiText(payload);
  if (!text) {
    throw new HttpsError("internal", "AI returned an empty response");
  }

  return {text, model: config.model};
});

exports.trackRecommendationEvent = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required");
  }

  const eventType = String(request.data?.eventType ?? "").trim();
  const restaurantId = String(request.data?.restaurantId ?? "").trim();
  if (!eventType || !restaurantId) {
    throw new HttpsError(
      "invalid-argument",
      "eventType and restaurantId are required",
    );
  }

  const payload = {
    userId: request.auth.uid,
    eventType,
    restaurantId,
    city: String(request.data?.city ?? "").trim(),
    category: String(request.data?.category ?? "").trim(),
    source: String(request.data?.source ?? "app").trim(),
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  await db.collection("users")
    .doc(request.auth.uid)
    .collection("recommendationSignals")
    .add(payload);

  await db.collection("restaurantDailyStats").doc(
    `${restaurantId}_${new Date().toISOString().slice(0, 10)}`,
  ).set({
    restaurantId,
    city: payload.city,
    category: payload.category,
    [`counts.${eventType}`]: admin.firestore.FieldValue.increment(1),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});

  return {ok: true};
});

exports.backfillRestaurantMetadata = onCall(async (request) => {
  await requireAdmin(request);

  const limit = Math.max(1, Math.min(Number(request.data?.limit ?? 50), 200));
  const startAfterId = String(request.data?.startAfterId ?? "").trim();

  let query = db.collection("restaurants").orderBy(admin.firestore.FieldPath.documentId()).limit(limit);
  if (startAfterId) {
    query = query.startAfter(startAfterId);
  }

  const snapshot = await query.get();
  let processed = 0;
  for (const doc of snapshot.docs) {
    await syncRestaurantSearchMetadata(doc.id, doc.data());
    processed += 1;
  }

  return {
    processed,
    done: snapshot.docs.length < limit,
    lastId: snapshot.docs.length == 0 ? startAfterId : snapshot.docs[snapshot.docs.length - 1].id,
  };
});

exports.syncReviewAggregates = onDocumentWritten(
  "restaurants/{restaurantId}/reviews/{reviewId}",
  async (event) => {
    const restaurantId = event.params.restaurantId;
    await syncRestaurantReviewAggregates(restaurantId);
  },
);

exports.syncRestaurantSearchMetadata = onDocumentWritten(
  "restaurants/{restaurantId}",
  async (event) => {
    const restaurantId = event.params.restaurantId;
    const afterData = event.data?.after?.data();
    if (!afterData) {
      return;
    }
    await syncRestaurantSearchMetadata(restaurantId, afterData);
  },
);

exports.syncCampaignAggregates = onDocumentWritten(
  "restaurants/{restaurantId}/campaigns/{campaignId}",
  async (event) => {
    const restaurantId = event.params.restaurantId;
    await syncRestaurantCampaignFlags(restaurantId);
  },
);

exports.sendUpcomingReservationNotifications = onSchedule("every 30 minutes", async () => {
  const now = admin.firestore.Timestamp.now();
  const inThreeHours = admin.firestore.Timestamp.fromDate(
    new Date(Date.now() + 3 * 60 * 60 * 1000),
  );

  const snapshot = await db
    .collectionGroup("reservations")
    .where("status", "==", "confirmed")
    .where("scheduledAt", ">=", now)
    .where("scheduledAt", "<=", inThreeHours)
    .get();

  const jobs = snapshot.docs.map(async (doc) => {
    const data = doc.data();
    const userId = data.userId;
    if (!userId) return;
    const userDoc = await db.collection("users").doc(userId).get();
    const token = userDoc.data()?.fcmToken;
    if (!token) return;
    await admin.messaging().send({
      token,
      notification: {
        title: "Upcoming reservation",
        body: `${data.restaurantName || "Restaurant"} reservation is coming up soon.`,
      },
      data: {
        type: "reservation_reminder",
        reservationId: doc.id,
      },
    });
  });

  await Promise.all(jobs);
});

exports.sendNearbyCampaignDigests = onSchedule("every day 12:00", async () => {
  const snapshot = await db
    .collection("restaurants")
    .where("hasActiveCampaign", "==", true)
    .limit(20)
    .get();

  if (snapshot.empty) {
    logger.info("No campaign restaurants found");
    return;
  }

  const topRestaurant = snapshot.docs[0].data();
  await sendTopicNotification("new-restaurants", {
    title: "Nearby campaign picks",
    body: `${topRestaurant.name || "Restaurant"} has an active offer today.`,
  }, {
    type: "campaign_digest",
  });
});

exports.rotateSponsoredPlacements = onSchedule("every day 09:00", async () => {
  const snapshot = await db.collection("restaurantMonetization").get();
  const batch = db.batch();
  snapshot.docs.forEach((doc, index) => {
    batch.set(doc.ref, {
      prioritySlot: index + 1,
      rotatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  });
  await batch.commit();
});
