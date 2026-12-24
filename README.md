# ELIOR PLATOS — Corporate Cafeteria Food Ordering & Management Platform

A complete, functional, enterprise-ready multi-application cafeteria food ordering and pickup platform built with **Node.js + Express.js + Socket.IO + Firebase** and **three connected client applications**:
- **Employee Mobile App** (`apps/employee_app`) — Flutter, Riverpod, Dio, GoRouter, Secure Storage, Socket.IO Client, FCM
- **Vendor Mobile App** (`apps/vendor_app`) — Flutter, Riverpod, Dio, Secure Storage, Socket.IO Client, FCM
- **Admin Web Dashboard** (`apps/admin_dashboard`) — React.js, Vite, React Router, Axios, Recharts, Socket.IO Client

> **Scope Restriction:** Corporate office cafeteria ordering and pickup only. No delivery partner, external marketplace, or logistics module.

---

## Project Structure

```text
elior-platos/
├── apps/
│   ├── employee_app/          # Flutter Employee Ordering Mobile App
│   ├── vendor_app/            # Flutter Vendor Kitchen & Inventory App
│   └── admin_dashboard/       # React.js Admin Control Center
├── backend/                   # Centralized Node.js + Express + Socket.IO API
│   ├── src/
│   │   ├── config/            # env, firebase-admin, swagger OpenAPI
│   │   ├── controllers/
│   │   ├── services/          # business logic, pricing, tax, atomic stock
│   │   ├── repositories/      # Firestore + Local Firestore-compatible store
│   │   ├── middleware/        # auth, rbac, zod validation, rate limiter
│   │   ├── routes/
│   │   ├── validators/
│   │   ├── events/            # eventBus (Pub/Sub ready)
│   │   ├── sockets/           # authenticated Socket.IO rooms
│   │   ├── consumers/         # notification & analytics consumers
│   │   ├── utils/             # logger, cache, tokenHelper, seed
│   │   ├── app.js
│   │   └── server.js
│   ├── tests/                 # 20-scenario Jest + Supertest + Socket.IO suite
│   ├── Dockerfile
│   └── package.json
├── docs/                      # Architecture, DB, API, Flows, Test Cases, Deployment
└── firebase/                  # firestore.rules, firestore.indexes.json, storage.rules, firebase.json
```

---

## Quick Start (Run Locally)

### 1. Start the Centralized Backend
```bash
cd backend
npm install
npm start
```
- API runs at **`http://localhost:4000`**
- Interactive Swagger / OpenAPI docs: **`http://localhost:4000/api-docs`**
- Auto-seeds demo cafeterias (`CAF001`, `CAF002`), vendors (`VEN001`, `VEN002`), categories, food items, inventory, and demo accounts.
- **Firebase Mode (`DATA_MODE=auto`):**
  - If the **Firebase Emulator** is running (`npm run emulators` inside `backend/`) or a `serviceAccountKey.json` is configured in `.env`, the backend automatically connects to **Firebase Authentication (with custom claims), Cloud Firestore, Firebase Storage (for food image uploads via `POST /api/uploads/food-image`), and FCM**.
  - Otherwise, it falls back seamlessly to **Local Firestore-Compatible Mode** (`backend/data/firestore-local.json`).

### 2. Start the Admin Web Dashboard (React)
```bash
cd apps/admin_dashboard
npm install
npm run dev
```
Open **`http://localhost:5173`** and click **Demo Admin** or **Demo Super Admin**.

### 3. Run the Flutter Mobile Apps
```bash
# Employee App
cd apps/employee_app
flutter pub get
flutter run

# Vendor App
cd apps/vendor_app
flutter pub get
flutter run
```
*(Android Emulator automatically points to `http://10.0.2.2:4000`; Web/iOS/Desktop points to `http://localhost:4000`. You can also change the backend URL directly via the gear icon on the login screen.)*

---

## Demo Credentials (Pre-Seeded)

| Role | Email / ID | Password | Portal |
| :--- | :--- | :--- | :--- |
| **Employee** | `employee@elior.com` or `EMP1001` | `Employee@123` | Employee Mobile App |
| **Employee 2** | `meera@elior.com` or `EMP1002` | `Employee@123` | Employee Mobile App |
| **Vendor 1** | `vendor@elior.com` | `Vendor@123` | Vendor Mobile App |
| **Vendor 2** | `vendor2@elior.com` | `Vendor@123` | Vendor Mobile App |
| **Admin** | `admin@elior.com` | `Admin@123` | Admin Web Dashboard |
| **Super Admin** | `superadmin@elior.com` | `Admin@123` | Admin Web Dashboard |

---

## Running Automated Tests

```bash
# 1. Backend (20 end-to-end scenarios + Socket.IO real-time test)
cd backend && npm test

# 2. Admin Web Dashboard (Vite build + Vitest component tests)
cd apps/admin_dashboard && npm run build && npm test

# 3. Flutter Employee App (Analyze + Widget test)
cd apps/employee_app && flutter analyze && flutter test

# 4. Flutter Vendor App (Analyze + Widget test)
cd apps/vendor_app && flutter analyze && flutter test
```
