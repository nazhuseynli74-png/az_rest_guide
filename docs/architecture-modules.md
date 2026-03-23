# Modular Structure

## Current Direction

The codebase is moving from page-centric structure to feature-based modules.

Current feature barrels:

- `lib/src/features/auth`
- `lib/src/features/booking`
- `lib/src/features/discovery`
- `lib/src/features/profile`
- `lib/src/features/admin`

## Current Pattern

Primary architecture flow:

- UI
- Riverpod providers
- Use cases
- Gateway contracts
- Concrete data/auth/payment services

## Contracts

Contracts live in:

- `lib/src/domain/app_contracts.dart`

Current contracts:

- `AuthGateway`
- `RestaurantGateway`
- `PaymentGateway`
- `ProfileGateway`

## Use Cases

Use cases live in:

- `lib/src/domain/app_use_cases.dart`

Current use cases:

- `GetRestaurantsUseCase`
- `SubmitReservationUseCase`
- `SubmitReviewUseCase`
- `SignInWithEmailUseCase`
- `CreateAccountUseCase`
- `SignOutUseCase`
- `PayReservationDepositUseCase`

## Recommended Next Moves

- Physically move `discovery` pages and widgets under `features/discovery`
- Physically move `admin` pages under `features/admin`
- Introduce feature-local providers where global scope is not needed
- Split `main.dart` home screen into smaller feature widgets
- Add repository interfaces for analytics, loyalty, notifications, and favorites
