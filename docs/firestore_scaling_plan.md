# Firestore Scaling Plan

## 100k user target

- Read path must be Firestore-first with denormalized restaurant documents.
- Avoid fan-out queries across `users` for discovery screens.
- Keep discovery reads limited to one primary collection: `restaurants`.
- Move heavy ranking and recommendation aggregation to scheduled jobs or Cloud Functions.

## Recommended collections

### `restaurants/{restaurantId}`

Primary read model for discovery and maps.

Fields:

- `name`, `city`, `district`, `category`, `environment`
- `description`, `address`, `phone`, `website`, `instagram`, `email`
- `location: GeoPoint`
- `latitude`, `longitude`
- `images: string[]`
- `menuPreview: map[]`
- `priceRange`
- `isOpen`, `openingTime`, `closingTime`
- `availabilitySummary`
- `rating`, `reviewCount`
- `campaignCount`
- `isSponsored`, `sponsorshipTier`, `sponsorshipLabel`
- `searchKeywords: string[]`
- `rankingScore`
- `updatedAt`

### `restaurantSubmissions/{submissionId}`

- owner/admin workflow queue
- write-heavy but read-light

### `reservations/{reservationId}`

- `userId`, `restaurantId`, `status`, `scheduledAt`, `createdAt`
- keep restaurant display fields denormalized: `restaurantName`, `city`

### `users/{userId}`

- profile
- `favoriteRestaurantIds`
- `fcmToken`
- small preference fields only

### `users/{userId}/recommendationSignals/{signalId}`

- immutable event log for AI/recommendation training
- event types: `view`, `favorite`, `reservation`, `review`, `search_click`

### `restaurantDailyStats/{restaurantId_yyyyMMdd}`

- pre-aggregated counters
- `views`, `favorites`, `reservations`, `reviews`, `ratingDelta`

### `rankingSnapshots/{snapshotId}`

- precomputed lists like `topRatedBaku`, `popularFamily`, `nearbyBoosted`

## Query strategy

- Home feed: query `restaurants` by `city` and sort client-side from a limited batch.
- City/category pages: `where(city == X)` + optional `category`.
- Maps: same city query, only documents with coordinates.
- Admin: separate collections, never scan the full restaurant collection for moderation.

## 100k scale rules

- Do not store large review arrays inside the hot discovery document forever.
- Keep `restaurants` under a few KB if possible.
- Move full reviews to `restaurants/{id}/reviews/{reviewId}` when review volume grows.
- Use scheduled aggregation to keep `rating`, `reviewCount`, `rankingScore` on the parent doc.
- Cache popular feeds in local storage or CDN-backed JSON if they become very hot.

## Rollout in this repo

1. Firestore-backed read repository is now added.
2. Existing mutation path still falls back to the current API/offline flow.
3. Next step should be moving writes for menu/images/availability into Cloud Functions.
