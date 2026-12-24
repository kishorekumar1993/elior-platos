# ELIOR PLATOS — Production Deployment Proposal

## 1. Environments
- **Development**: Local Node.js + Local Firestore-compatible store or Firebase Emulator Suite.
- **Staging**: Google Cloud Run (`elior-platos-api-staging`) + Firebase Hosting + Firebase Staging Project.
- **Production**: Google Cloud Run (`elior-platos-api-prod`) + Firebase Hosting + Cloud Firestore + Secret Manager.

## 2. Backend Deployment (Google Cloud Run)
```bash
gcloud builds submit --tag gcr.io/PROJECT_ID/elior-platos-api ./backend
gcloud run deploy elior-platos-api \
  --image gcr.io/PROJECT_ID/elior-platos-api \
  --platform managed \
  --region asia-south1 \
  --min-instances 1 \
  --set-env-vars DATA_MODE=firebase,NODE_ENV=production
```

## 3. Admin Dashboard Deployment (Firebase Hosting)
```bash
cd apps/admin_dashboard && npm run build
cd ../../firebase && firebase deploy --only hosting,firestore:rules,firestore:indexes,storage
```

## 4. Flutter Mobile Releases
```bash
# Employee App
cd apps/employee_app && flutter build appbundle --release
# Vendor App
cd apps/vendor_app && flutter build appbundle --release
```
