# Phase 1 - Core Architecture and Feature Stabilization

Status legend: [x] done, [ ] pending, [~] in progress

## Step 1.1 - Owner-Company Hierarchy
- [x] Store companyIds on /users/{uid} and use user profiles as the source of truth.
- [x] Company creation updates owner user profile with new companyId.
- [x] Owner sign-in flow loads company list from user profile and auto-selects when single.
- [x] Migration fallback from legacy ownerIds/partnerEmails with user profile backfill.
- [~] Partner invite acceptance flow for users without profiles (TODO in code).

## Step 1.2 - Security Rules & Data Alignment
- [x] Replaced demo rules with owner-centric access checks using user.companyIds.
- [x] Scoped company data access to owners/partners (companyIds) and staff sessions.
- [x] Kept staff login reads functional (signed-in required) with TODOs to tighten.
- [x] Migration path: owner login fallback backfills user.companyIds from legacy fields.
- [~] Partner linking now best-effort; pending invite flow TODO.

## Step 1.3 - Firestore Indexes
- [x] Added composite index for products ordered by category + name.
- [~] Add more indexes as Firestore query errors appear (TODO: capture error links).

## Step 1.4 - Persist & Guard Active Company
- [x] Persist active company per user and restore on next launch.
- [x] Guard owner/staff shells when no active company is selected.
- [x] Add repository-level companyId guards to prevent data fetches when unset.

## Step 1.5 - Enforce Multi-Tenancy in Repositories
- [x] Added companyId guards in repositories and legacy data access layers.
- [x] Repositories now early-return or throw when active company is missing.

## Step 1.6 - Architecture Guardrails (Lint/CI)
- [x] Added architecture guard script to block cross-feature imports.
- [x] Added CI workflow to run architecture guard + flutter analyze.
- [~] Tighten guard rules once legacy UI/core modules are fully migrated.

## Step 1.7 - Unified Auth Error Mapping
- [x] Added shared auth error mapper for Firebase errors.
- [x] Updated auth controllers to return user-friendly messages.

## Step 1.8 - Shared Form Validators
- [x] Added shared validators and refactored auth form validation to use them.

## Step 1.9 - Store User Profile Globally
- [x] Added global user profile provider and auth-state sync.
- [x] Load user profile after sign-in and clear on staff login/sign-out.

## Step 1.10 - Staff Session Cleanup on Sign-Out
- [x] Delete staffSessions record on staff logout with inactive fallback.

## Step 1.11 - Centralize Auth Helper Functions
- [x] Added FirebaseService auth helpers (password reset, email verification, token refresh).
- [x] Routed owner sign-out through auth repository.

## Step 1.12 - Company Switching Logic
- [x] Added company switch controller to validate access and persist active company.
- [x] Wired company switching in owner company selection flows.

## Step 1.13 - Partner Invite & Leave Workflows
- [x] Added invite records and partner linking on invite.
- [x] Added leave company flow with last-owner guard.

## Step 1.14 - Company Switching UI
- [x] Added active-company indicator in company list.
- [x] Added quick switch menu in owner home app bar.

## Step 1.15 - Invite Acceptance & Leaving Flows (UI)
- [x] Added pending invite UI with accept/decline actions.
- [x] Added staff leave flow with deactivation.

## Step 1.16 - Seed Data on Company Creation
- [x] Added debug-only seeding of supplier and sample product/inventory.

## Step 1.17 - Company Deletion Workflow
- [x] Added owner-only delete request (soft delete) and UI confirmation.
- [x] Added backend cleanup TODOs for full deletion.

## Step 1.18 - Finalize Order Creation Controller
- [x] Added order creation controller with validation and repository save.
- [x] Wired OrderCreateScreen to OrderCreateController.

## Step 1.19 - Connect OrderCreateScreen to Controller
- [x] Order create form submits through controller with loading + feedback.

## Step 1.20 - Move Order Form State to Riverpod
- [x] Moved order form inputs to OrderFormController state.
- [x] Updated OrderCreateScreen to read/write form state via Riverpod.

## Step 1.21 - Order History Logging
- [x] Added order history logging in OrdersRepository.
- [x] Added orderHistoryProvider for streaming history.

## Step 1.22 - Track On-Order Products
- [x] Increment/decrement onOrderQty when orders are created/delivered.
- [x] Display on-order quantities in Inventory list.

## Step 1.23 - Reuse Inventory Adjustment Methods
- [x] Centralized warehouse adjustments in InventoryRepository.
- [x] OrdersRepository reuses shared inventory adjustment logic.

## Step 1.24 - Order Cancellation Policy & Audit
- [x] Added cancel order flow with audit fields (canceledAt/canceledBy).
- [x] Added cancellation UI with confirmation and status styling.
- [x] Release on-order quantities when an order is canceled.

## Step 1.25 - Migrate Product Form to New Models
- [x] Updated Add/Edit Product screen to use ProductModel and InventoryModel.
- [x] Switched product save logic to InventoryRepository.saveProduct.

## Step 1.26 - Dedicated Restock Screen
- [x] Replaced restock dialog with QuantitySlider-based UI.
- [x] Restock uses InventoryRepository with active company guard.

## Step 1.27 - Inventory History Logging
- [x] Added inventory history logging in InventoryRepository.
- [x] Logged restocks, adjustments, and delivered order stock changes.
- [x] Added inventoryHistoryProvider for streaming logs.

## Step 1.28 - Restock Action Provider with Validation
- [x] Added restock action controller with validation and error handling.
- [x] Wired restock UI to use the controller.

## Step 1.29 - Log Restock Events
- [x] Restock action controller logs inventory history entries.
- [x] Restock UI shows stock update confirmation.

## Step 1.30 - Low-Stock Threshold Alerts
- [x] Repository updates set bar/warehouse low flags after inventory changes.
- [x] Added low-stock provider to surface alerts to the UI.

## Step 1.31 - Typed Errors for Inventory Operations
- [x] Added InventoryException types and Firebase error mapping.
- [x] Inventory operations now throw typed errors consumed by UI/controllers.

## Remaining steps
- [x] 1.8
- [x] 1.9
- [x] 1.10
- [x] 1.11
- [x] 1.12
- [x] 1.13
- [x] 1.14
- [x] 1.15
- [x] 1.16
- [x] 1.17
- [x] 1.18
- [x] 1.19
- [x] 1.20
- [x] 1.21
- [x] 1.22
- [x] 1.23
- [x] 1.24
- [x] 1.25
- [x] 1.26
- [x] 1.27
- [x] 1.28
- [x] 1.29
- [x] 1.30
- [x] 1.31
