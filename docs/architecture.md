# ELIOR PLATOS — System Architecture

## 1. Architecture Overview
ELIOR PLATOS uses a **centralized modular monolithic backend** (`Node.js + Express.js + JavaScript`) serving three dedicated client applications:
1. **Employee Mobile App (`apps/employee_app`)**: Flutter + Dart + Riverpod + Dio + GoRouter + Flutter Secure Storage + Socket.IO Client + FCM.
2. **Vendor Mobile App (`apps/vendor_app`)**: Flutter + Dart + Riverpod + Dio + GoRouter + Flutter Secure Storage + Socket.IO Client + FCM.
3. **Admin Web Dashboard (`apps/admin_dashboard`)**: React.js + Vite + React Router + Axios + Recharts + Socket.IO Client.

```mermaid
flowchart TB
    EMP["Employee Mobile App\n(Flutter)"] --> API
    VEN["Vendor Mobile App\n(Flutter)"] --> API
    ADM["Admin Web Dashboard\n(React + Recharts)"] --> API

    subgraph Backend["Centralized Node.js + Express Backend"]
        API["REST API (/api/*) + Auth + RBAC + Zod Validation"]
        SIO["Socket.IO Server\n(Authenticated Rooms)"]
        BUS["EventBus / Optional Pub/Sub"]
        CONS["Notification & Analytics Consumers"]
        CACHE["In-Memory / Optional Redis Cache"]
    end

    API --> FS["Cloud Firestore (Transactions + Persistence)"]
    API --> AUTH["Firebase Authentication / JWT"]
    API --> ST["Firebase Storage (Food Images)"]
    API --> FCM["Firebase Cloud Messaging (Push Alerts)"]
    API --> SIO
    API --> BUS
    BUS --> CONS
    API --> CACHE
```

## 2. Core Architectural Decisions
- **Zero Client Business Logic**: Pricing, tax calculation (`5%`), stock deductions, order state transitions, and payment verification live exclusively in the Node.js backend.
- **Real-Time Communication**: Socket.IO authenticates every socket handshake and isolates messages into role/tenant rooms (`user:{userId}`, `vendor:{vendorId}`, `cafeteria:{cafeteriaId}`, `admin:monitoring`).
- **Concurrency Safety**: Inventory and order operations execute inside Firestore transactions (`db.runTransaction(...)`), preventing negative stock and duplicate orders.
- **Idempotency**: Duplicate order requests sharing the same `idempotencyKey` return the existing order safely without double-deducting stock.
- **Scope Boundary**: Office cafeteria ordering and pickup only—no delivery partner, logistics, or live delivery map tracking.
