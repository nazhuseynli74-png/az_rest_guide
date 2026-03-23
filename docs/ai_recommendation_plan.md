# AI Recommendation Plan

## Current upgrade

The app now supports a richer recommendation context:

- favorite-derived category affinity
- preferred category boost
- city affinity
- recent-view boost
- campaign boost
- sponsored weight
- review recency boost
- diversity penalty to avoid same-category repetition

## Next level architecture

### Online scoring

Use a hybrid score:

- business score: rating, reviewCount, campaignCount, sponsorship
- intent score: city, category, budget, family/music/outdoor intent
- behavior score: views, favorites, reservations, reviews
- context score: distance, open now, availability now

### Offline aggregation

Daily or hourly build:

- `restaurantDailyStats`
- `userTasteProfiles`
- `rankingSnapshots`

### AI layer

For chat recommendations:

- retrieve top 20 by structured filters first
- rerank with LLM only on short candidate set
- never let the model search the entire dataset directly

## Suggested user taste profile

`users/{userId}/tasteProfile/main`

Fields:

- `topCategories`
- `topCities`
- `budgetBand`
- `prefersFamily`
- `prefersLiveMusic`
- `prefersOutdoor`
- `lastUpdatedAt`
