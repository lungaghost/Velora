# VELORA Marketplace — Admin & Staff Foundation (Upgrade 2)

This package builds on the existing VELORA backup and keeps the existing storefront and marketplace flows in place.

## What's included

- Administrator overview with order, customer, product, seller and recorded order-value indicators.
- Marketplace management account directory with search and copyable account IDs.
- Staff access assignment with four controlled roles: catalogue manager, order manager, support agent and finance viewer.
- Staff workspace with read-only catalogue or order queues according to the assigned role.
- Finance overview using the existing `seller_financial_summary` view and payout request records.
- Supplier application review and order-status update UI handlers, which were referenced by the old page but missing from its JavaScript.
- Seller finance summary and payout-request UI handlers, which were referenced by the old page but missing from its JavaScript.
- SQL migration to create secure staff assignment RPC and scoped staff read policies.
- Fix for recursive administrator profile-directory RLS policy.

## Deployment order

1. Back up the Supabase database and the currently hosted website.
2. Run `velora_admin_staff_migration.sql` in Supabase SQL Editor.
3. Confirm the SQL ends with `VELORA admin and staff foundation installed` and no error.
4. Replace the hosted website's `index.html` with the one in this package.
5. Sign out and sign back in as the administrator.
6. Check Administrator overview, Management, Staff & access, Finance, applications, products and orders.
7. Assign a test customer account a staff role and test that account separately.

## Important limits

- Staff workspaces are read-only in this upgrade. Staff cannot approve products, change order statuses, issue refunds or change finance records.
- Finance-viewer staff role is reserved but intentionally does not expose seller financial data until a separate least-privilege finance policy is designed and tested.
- Payment collection is still not integrated. The existing checkout remains pending/EFT-only. Do not advertise card or automated payments as active.
- Payout request listing is read-only for administrators in this release. Approval/paid actions need exact confirmation of the live payout RPC signatures and payout table columns before being wired.
- The dashboard totals are based on records currently readable through Supabase and are not audited accounting figures.
- Never place a Supabase service-role key in browser code.

## Verification

The JavaScript was checked with `node --check`. This is a static syntax check, not a live Supabase integration test. Test on a staging project or backed-up database before public deployment.
