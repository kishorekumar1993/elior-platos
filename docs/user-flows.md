# ELIOR PLATOS — End-to-End User Flows

## 1. Employee Ordering & Pickup Flow
1. Employee signs in via Email or Employee ID (`employee@elior.com` / `EMP1001`).
2. Home dashboard displays assigned office cafeteria, categories (`Breakfast`, `Lunch`, `Snacks`, `Beverages`), featured/popular dishes, and active orders.
3. Employee browses food details (ingredients, prep time, veg/non-veg, customizations, special instructions) and adds to cart.
4. Backend calculates item totals, subtotal, and 5% tax.
5. At checkout, employee picks an available pickup slot and simulated payment outcome (`SUCCESS`, `FAILURE`, `PENDING`).
6. Upon payment verification, backend atomically deducts stock, assigns unique Order ID (`PLT*`) + 4-digit Pickup OTP, emits Socket.IO `order.created` to the vendor, and triggers notification.
7. Employee tracks real-time status updates (`NEW` → `ACCEPTED` → `PREPARING` → `READY FOR PICKUP` → `COMPLETED`) and views receipt / order history / reorder.

## 2. Vendor Order & Inventory Flow
1. Approved vendor signs in (`vendor@elior.com`).
2. Live dashboard displays today's order counts by status and today's sales.
3. New paid orders arrive in real time via Socket.IO.
4. Vendor accepts (`ACCEPTED`) or rejects with mandatory reason (`REJECTED`, triggering stock restoration & refund).
5. Vendor transitions `ACCEPTED` → `PREPARING` → `READY FOR PICKUP` → confirms handover (`COMPLETED`, optional OTP verification).
6. Vendor manages food items, toggles availability, and adjusts inventory stock transactionally (negative stock blocked).

## 3. Admin Governance Flow
1. Admin signs in (`admin@elior.com` or `superadmin@elior.com`).
2. Manages cafeterias, vendors (create/approve/reject), employees, food categories/items, and monitors orders/payments in real time.
3. Views Recharts analytics, exports CSV sales reports, and inspects role permissions and audit logs.
