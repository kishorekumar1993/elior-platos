# ELIOR PLATOS — Firestore Database Design

## 1. Collections
| Collection | Document ID | Key Fields & Purpose |
| :--- | :--- | :--- |
| `users` | `USR-*` | `name`, `email`, `employeeId`, `passwordHash`, `role`, `vendorId`, `cafeteriaId`, `department`, `officeLocation`, `status`, `fcmTokens[]` |
| `vendors` | `VEN*` | `name`, `businessName`, `email`, `phone`, `cafeteriaId`, `approvalStatus`, `status`, `userId` |
| `cafeterias` | `CAF*` | `name`, `officeLocation`, `building`, `operatingHours`, `pickupSlots[]`, `vendorIds[]`, `isActive` |
| `food_categories` | `CAT-*` | `name` (`Breakfast`, `Lunch`, `Snacks`, `Beverages`), `description`, `displayOrder`, `isActive` |
| `food_items` | `FOOD*` | `name`, `description`, `ingredients[]`, `price`, `categoryId`, `vendorId`, `cafeteriaId`, `imageUrl`, `isVeg`, `prepTimeMinutes`, `stock`, `lowStockThreshold`, `isAvailable`, `customizations[]` |
| `inventory` | `FOOD*` | `foodItemId`, `vendorId`, `cafeteriaId`, `stock`, `lowStockThreshold`, `isLowStock`, `history[]` (`delta`, `newStock`, `reason`, `actorId`, `timestamp`) |
| `carts` | `userId` | `userId`, `cafeteriaId`, `vendorId`, `items[]`, `subtotal`, `taxAmount`, `totalAmount` |
| `orders` | `PLT*` | `orderNumber`, `idempotencyKey`, `userId`, `employeeId`, `employeeName`, `cafeteriaId`, `vendorId`, `items[]` (with price snapshots), `subtotal`, `taxAmount`, `totalAmount`, `pickupSlot`, `pickupOtp`, `paymentStatus`, `status`, `rejectionReason`, `statusHistory[]` |
| `payments` | `PAY-*` | `transactionRef`, `orderId`, `userId`, `vendorId`, `cafeteriaId`, `amount`, `method`, `status` (`SUCCESS`, `FAILURE`, `PENDING`, `REFUNDED`) |
| `notifications` | `NTF-*` | `userId`, `title`, `body`, `type`, `referenceId`, `isRead`, `createdAt` |
| `roles` | `roleName` | `name` (`SUPER_ADMIN`, `ADMIN`, `VENDOR`, `EMPLOYEE`), `permissions[]` |
| `audit_logs` | `AUD-*` | `actorId`, `actorName`, `actorRole`, `action`, `entityType`, `entityId`, `details` |

## 2. Security Rules & Indexes
Defined in [firestore.rules](file:///d:/Project/Elior/elior-platos/firebase/firestore.rules) and [firestore.indexes.json](file:///d:/Project/Elior/elior-platos/firebase/firestore.indexes.json):
- Direct client writes are denied across all collections; writes go through authenticated backend REST endpoints.
- Reads are isolated by `userId`, `vendorId`, and admin roles.
