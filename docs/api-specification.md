# ELIOR PLATOS — REST API Specification

Interactive OpenAPI / Swagger documentation is served directly at **`GET /api-docs`** (and raw JSON at **`GET /api-docs.json`**) when the backend runs.

## Authentication
All `/api/*` endpoints (except `/api/auth/login` and `/api/auth/forgot-password`) require:
`Authorization: Bearer <token>`

## Endpoints Summary
- **Auth (`/api/auth`)**: `POST /login`, `POST /forgot-password`, `POST /logout`, `GET /me`, `POST /fcm-token`
- **Users (`/api/users`)**: `PATCH /profile`, `GET /`, `POST /employees`, `PATCH /:id`
- **Cafeterias (`/api/cafeterias`)**: `GET /`, `GET /:id`, `POST /`, `PATCH /:id`
- **Categories (`/api/categories`)**: `GET /`, `POST /`, `PATCH /:id`
- **Food Items (`/api/food-items`)**: `GET /`, `GET /:id`, `POST /`, `PATCH /:id`, `PATCH /:id/availability`, `DELETE /:id`
- **Cart (`/api/cart`)**: `GET /`, `POST /items`, `PATCH /items/:itemId`, `DELETE /`
- **Orders (`/api/orders`)**: `GET /`, `GET /:id`, `POST /`, `POST /:id/cancel`
- **Vendors (`/api/vendors`)**: `GET /orders`, `POST /orders/:id/accept`, `POST /orders/:id/reject`, `PATCH /orders/:id/status`, `POST /orders/:id/complete`, `GET /`, `POST /`, `PATCH /:id`, `POST /:id/approve`, `POST /:id/reject`
- **Inventory (`/api/inventory`)**: `GET /`, `POST /:foodItemId/adjust`
- **Payments (`/api/payments`)**: `GET /`, `POST /simulate`
- **Notifications (`/api/notifications`)**: `GET /`, `PATCH /:id/read`
- **Reports (`/api/reports`)**: `GET /overview`, `GET /export` (CSV)
- **Admin (`/api/admin`)**: `GET /employees`, `POST /employees`, `GET /vendors`, `POST /vendors`, `GET /cafeterias`, `POST /cafeterias`, `GET /orders`, `GET /payments`, `GET /roles`, `PUT /roles/:roleName/permissions`, `GET /audit-logs`, `GET /events`

## Sample Order API
**Request (`POST /api/orders`):**
```json
{
  "cafeteriaId": "CAF001",
  "items": [{ "foodItemId": "FOOD001", "quantity": 2 }],
  "pickupSlot": "13:00-13:15",
  "paymentMode": "MOCK"
}
```
**Response (`201 Created`):**
```json
{
  "success": true,
  "message": "Order created successfully",
  "data": {
    "orderId": "PLT10002",
    "status": "NEW",
    "paymentStatus": "SUCCESS",
    "totalAmount": 336
  }
}
```
