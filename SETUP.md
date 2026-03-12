# MediaPOS - Setup Guide

## 1. Supabase Setup

1. Create a new project at https://supabase.com
2. Go to SQL Editor and run the contents of `supabase/schema.sql`
3. Copy your Project URL and anon key from Settings > API

## 2. Configure the App

Open `lib/core/constants/app_constants.dart` and replace:

```dart
static const String supabaseUrl = 'YOUR_SUPABASE_URL';
static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

## 3. Android Setup

Add to `android/app/src/main/AndroidManifest.xml` inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.VIBRATE" />
<uses-permission android:name="android.permission.INTERNET" />
<uses-feature android:name="android.hardware.camera" android:required="false" />
```

Set minSdkVersion in `android/app/build.gradle`:
```gradle
minSdkVersion 21
```

## 4. iOS Setup

Add to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Camera is required to scan product barcodes</string>
```

## 5. Install Dependencies

```bash
cd media_pos
flutter pub get
```

## 6. Run the App

```bash
flutter run
```

## App Architecture

```
lib/
├── core/           # Constants, theme, router
├── data/
│   ├── models/     # Data models (Product, Sale, etc.)
│   └── repositories/  # Supabase data access
├── providers/      # Riverpod state management
├── features/
│   ├── auth/       # Login, Register, Setup Business
│   ├── dashboard/  # Main dashboard
│   ├── products/   # Product catalog management
│   ├── sales/      # POS screen + sales history
│   ├── inventory/  # Stock management + low-stock alerts
│   └── settings/   # Business settings + cashier permissions
└── shared/
    └── widgets/    # Reusable widgets (scanner, drawer)
```

## User Roles

### Owner
- Full access to all features
- Manage cashiers and their permissions
- View all reports

### Cashier
- Can always: make sales (scan barcode + checkout)
- Requires permission: add/edit/delete products, manage inventory, view reports, apply discounts

## Features

- **Barcode Scanning**: Uses device camera to scan products
- **POS**: Cart-based checkout with payment method selection
- **Low Stock Alerts**: Push notifications when inventory falls below threshold
- **Role-Based Access**: Owner controls what each cashier can do
- **Sales History**: Full transaction log grouped by date
- **Inventory Management**: View and update stock levels
