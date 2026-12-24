# ELIOR PLATOS — Test Cases & Verification Matrix

Automated backend verification covers all 20 scenarios in `backend/tests/elior-platos.test.js`:

| # | Scenario | Expected Behaviour | Verified |
| :--- | :--- | :--- | :--- |
| 1 | Employee login | Login with email or `EMP1001` succeeds; inactive blocked | Yes |
| 2 | Vendor login | Approved vendor succeeds; non-vendor blocked on vendor portal | Yes |
| 3 | Admin login | Admin/SuperAdmin succeeds; employee blocked on admin portal | Yes |
| 4 | Unauthorized API access | Missing token returns 401; employee on admin API returns 403 | Yes |
| 5 | Food menu loading | Returns 4 categories & cafeteria-scoped items | Yes |
| 6 | Cart operations | Add/update/clear calculates server subtotal & 5% tax | Yes |
| 7 | Order creation | Server computes totals, creates `PLT*` order & OTP | Yes |
| 8 | Duplicate order prevention | Replayed `idempotencyKey` returns existing order | Yes |
| 9 | Stock validation | Over-order or negative stock adjustment returns 400 | Yes |
| 10 | Vendor accept order | `NEW` → `ACCEPTED` succeeds | Yes |
| 11 | Vendor reject order | Requires reason; sets `REJECTED`, `REFUNDED`, restores stock | Yes |
| 12 | Preparation status | `ACCEPTED` → `PREPARING` succeeds | Yes |
| 13 | Ready for pickup | `PREPARING` → `READY FOR PICKUP` succeeds | Yes |
| 14 | Order completion | Blocks completion before `READY FOR PICKUP`; validates OTP | Yes |
| 15 | Real-time Socket.IO updates | Employee receives exact sequence of Socket.IO events | Yes |
| 16 | Admin order monitoring | Admin sees all orders across cafeterias/vendors | Yes |
| 17 | Sales & CSV export | Aggregates sales & exports valid CSV | Yes |
| 18 | Vendor/Employee isolation | Vendor 2 & Employee 2 blocked from others' orders (403) | Yes |
| 19 | Payment simulation | `FAILURE` returns 402; `PENDING` transitions to `NEW` on `SUCCESS` | Yes |
| 20 | Error & validation handling | 400 Zod details, 404 route handler, role listing | Yes |
