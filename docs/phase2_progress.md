# Phase 2 - Extended Features & Cleanup

Status legend: [x] done, [ ] pending, [~] in progress

## Step 2.1 - Notes Create/Edit UI
- [x] Added note create/edit bottom sheet with title/body/tags/done.
- [x] Wired NoteActionController upsert/delete actions with feedback.
- [x] Allow all roles to create/edit; delete restricted to owner/manager.

## Step 2.2 - Note Detail & Edit Sheet
- [x] Added note detail bottom sheet with full content and tag list.
- [x] Added edit action from detail sheet to reuse note editor.

## Step 2.3 - User Mentions in Notes
- [x] Added mention parsing for @name and @<<Full Name>> patterns.
- [x] Resolved mentions to user IDs and stored in note documents.

## Step 2.4 - Tag Filtering & Show Done
- [x] Added filtered notes provider (tag + done + search).
- [x] Added tag filter chips in Notes UI.

## Step 2.5 - Notifications on Mentions/Closures
- [x] Added notification writes for new mentions and note closures.
- [x] Stored notification docs under user notifications subcollections.

## Step 2.6 - Search & Tag Utilities in Repository
- [x] Added search helper and tag normalization utilities.
- [x] Added add/remove tag helpers that update timestamps.

## Step 2.7 - Load Staff Permissions per Company
- [x] Added staff permission mapping by role with per-user overrides.
- [x] Loaded current staff member record to derive permissions per company.

## Step 2.8 - Role-Based Permission Logic
- [x] Expanded role permissions for company settings, invites, staff, and notes.
- [x] Gated Settings actions based on role permissions.

## Step 2.9 - Repository-Backed Staff Management
- [x] Staff list/add/remove flows now use repository-backed providers.
- [x] Cleaned remaining legacy staff stream refresh in staff UI.

## Step 2.10 - Permission Gating Service
- [x] Added centralized permission service + action enum.
- [x] Updated Notes, Inventory restock, and Settings to use permission checks.

## Step 2.11 - Staff Quick Actions
- [x] Added a Quick tab with low stock and note shortcuts.
- [x] Added mention shortcut filter for staff notes.

## Step 2.12 - Dedicated Staff Screens
- [x] Added staff-specific Inventory/Orders wrappers with permission gating.
- [x] Wired staff navigation to dedicated screens.

## Step 2.13 - Admin Flag via Auth Claims
- [x] Replaced adminMode toggle with auth claim checks.
- [x] Refresh admin claims on owner sign-in/sign-up.

## Step 2.14 - Owner Dashboard Providers
- [x] Added per-company summary provider for key KPIs.
- [x] Added portfolio summary provider across owner companies.

## Step 2.15 - Network-Wide Analytics
- [x] Added network order and note analytics providers.
- [x] Added dashboard toggle for company vs network stats.

## Step 2.16 - Wire Plan Toggle to Backend
- [x] Added CompanyRepository update for plan changes.
- [x] Connected AdminCheckScreen toggle to repository update.

## Step 2.17 - Plan Update UX
- [x] Gated orders/suppliers permissions based on plan and role.
- [x] Applied plan overrides to permission checks for immediate UI feedback.

## Step 2.18 - Suppliers via Repository
- [x] Suppliers list now streams through SuppliersRepository.
- [x] Add/edit/delete supplier actions now use repository calls.

## Step 2.19 - Supplier Contact Validation
- [x] Added email/phone format validators in the supplier form.
- [x] Added duplicate supplier checks for name/email/phone.

## Step 2.20 - Staff PIN Reset & Audit
- [x] Added staff PIN reset with audit metadata in repository.
- [x] Added Reset PIN action in staff management UI.

## Step 2.21 - Route Parameters for Details
- [x] Order detail route now uses path parameters (/orders/:orderId).
- [x] Order detail navigation passes path parameters for deep linking.

## Step 2.22 - Role/Plan Based Redirects
- [x] Added router redirects for staff vs owner destinations.
- [x] Added plan-gated redirects for suppliers/order creation.

## Step 2.23 - Per-Company Theme Customization
- [x] Added per-company theme seed support and dynamic theming.
- [x] Added Settings UI to pick a theme color.
- [x] Added custom hex input and logo-based palette suggestion.
- [x] Added company logo URL storage and branded header in settings.

## Step 2.24 - Remove Legacy CompanySummary
- [x] Replaced legacy company summary provider usage with CompanyModel streams.
- [x] Removed _CompanySummary and related providers.

## Step 2.25 - Delete Legacy Product Models
- [x] Migrated order creation to use ProductModel providers.
- [x] Removed legacy _Product/_ProductInventory classes and providers.

## Step 2.26 - Replace Legacy Firestore Providers
- [x] Removed legacy Firestore providers and legacy staff/order models.
- [x] Ensured remaining providers use repository-backed streams.

## Step 2.27 - Remove Obsolete Stream Providers
- [x] Removed obsolete Firestore providers file and moved suppliers provider.
- [x] Confirmed remaining streams are repository-backed.

## Step 2.28 - Connectivity Integration
- [x] Added connectivity_plus integration and online/offline provider.
- [x] Added offline banner and guarded write actions when offline.

## Remaining steps
- [x] 2.29 - Firestore Security Hardening
  - Replaced broad company wildcard write/read with collection-level RBAC checks.
  - Added strict company access checks + staff permission gates in rules.
  - Added anonymous `staffLoginAttempts` flow to support staff PIN login without opening cross-company staff reads.
- [x] 2.30 - Order & Inventory Workflow Completion
  - Upgraded order flow to `added -> confirmed -> received` with backward compatibility for legacy `pending/delivered`.
  - Added receive flow question ("Did everything arrive?") with missing-item capture (product/qty/reason).
  - Added editable order quantities in confirmed/received stages.
  - Added grouped collapsible inventory lists, search by product/group, and inventory-to-order shortcut.
  - Added dual-mode slider handling: real stock update vs visual marker-only mode.
- [x] 2.31 - Owner Controls: Notifications + Backup
  - Added owner notification toggles in company settings (low stock, order lifecycle, note events).
  - Added editable/copyable business/company code with staff PIN mapping updates.
  - Added owner-only backup generation (JSON) and restore with double confirmation and intentional overwrite behavior.
  - Added dismissible periodic backup reminder state.
- [x] 2.32 - Export/Print/Email Snapshots
  - Added shared export action flow (copy/share/print/email draft) for operational snapshots.
  - Added snapshot exports on Inventory, Orders, Suppliers, and Company History screens.
  - Added structured snapshot headers with company scope and generation timestamp.
- [x] 2.33 - Supplier Network Dashboard View
  - Added owner supplier-network aggregation across owned companies.
  - Added cross-company supplier card section in network dashboard mode with open/recent order signals.
  - Added per-product open-order status badges on Inventory tiles for faster shift decisions.
- [~] 2.34 - Inventory + Orders Hardening Pass
  - Refactored inventory rows to always show status badges, quantities, and a persistent slider.
  - Slider now prompts for `visual marker` vs `real quantity` and persists marker fields in Firestore.
  - Added low-products filter mode powered by derived stock-status query (no full inventory scan).
  - Added group header badges (critical/low/ordered counts).
  - Added order list incremental loading control (`Load more`) and safer supplier/product dropdown de-duplication.
- [~] 2.35 - Settings, Security, and Data Model Sync
  - Settings now uses a dedicated `Manage Notifications` sheet instead of exposing all toggles inline.
  - Added `noteCreated` notification setting field to company model serialization.
  - Tightened Firestore rules for company-scoped writes, granular staff permissions, and order status transitions.
  - Updated staff/order repositories to always include `companyId` on writes that rules now validate.
- [x] 2.36 - Runtime Crash Stabilization (Orders + Config)
  - Normalized product/supplier IDs in order create UI, controller state, and save payloads to prevent duplicate dropdown-value assertions.
  - Kept initial product preselection deferred via post-frame callback to avoid provider mutation during build.
  - Resolved `firebase.json` merge markers and restored valid Firestore config entry.
- [x] 2.37 - Analyzer Cleanup Pass (Inventory + Notes)
  - Replaced retry `refresh` calls with `invalidate` in inventory error-retry paths.
  - Fixed slider typing (`num` vs `double`) and async-context safety checks after awaited operations.
  - Migrated deprecated form/radio usage to newer APIs (`initialValue`, `RadioGroup`).
- [x] 2.38 - Owner/Orders Loading + Compact Inventory UI Pass
  - Fixed Riverpod family key stability (`==/hashCode`) for owner dashboard company keys and order-detail keys to prevent endless loading loops.
  - Redesigned inventory product rows into a denser HUD-like layout with compact metrics and context icon badges.
  - Product card color now reacts live to slider level (red/yellow/green), and status/order markers are icon-based with tooltips.
- [x] 2.39 - Multi-Item Orders + Staff Workflow Reliability
  - Reworked order receive/edit inventory transactions to aggregate product deltas and read all docs before writes (fixes multi-item receive/update failures).
  - Added status visibility toggles on Orders (`added/confirmed/received/canceled`) and migrated open-order nav badges to a dedicated low-read query.
  - Stabilized staff permissions fallback while staff profile stream initializes, preventing temporary “can’t do anything” order states.
- [x] 2.40 - Actor Visibility + Dashboard Cost/Loading Optimization
  - Staff PIN login now syncs anonymous auth `displayName` from staff profile so order/note/inventory history logs carry actor names.
  - Updated Orders UI and export snapshots to show `Added/Confirmed/Received/Canceled by` actor labels.
  - Switched owner dashboard summary/network providers to aggregate count queries instead of full collection streams for faster load and lower read pressure.
  - History UI now prefers actor display name over email when both are present.
