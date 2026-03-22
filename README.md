# 🛍️ ShopApp - Flutter E-Commerce avec Supabase

Une application e-commerce complète construite avec Flutter et Supabase.

## ✨ Fonctionnalités

- 🔐 **Authentification** - Google, Apple, Email/Password
- 🏠 **Accueil** - Produits phares, catégories, bannière promo
- 📦 **Produits** - Liste, recherche, filtres, détails
- ❤️ **Favoris** - Wishlist persistante
- 🛒 **Panier** - Gestion temps réel avec Supabase Realtime
- 💳 **Paiement** - Stripe (carte) + PayPal
- 📋 **Commandes** - Historique + tracking temps réel
- 👤 **Profil** - Gestion compte + adresses
- 🔔 **Notifications** - Firebase + Supabase

---

## 🚀 Installation

### 1. Prérequis
```bash
flutter --version  # 3.x+
dart --version     # 3.x+
```

### 2. Cloner et installer les dépendances
```bash
cd ecommerce_app
flutter pub get
```

### 3. Configurer Supabase

#### Exécuter le schéma SQL
1. Ouvrez **Supabase Dashboard → SQL Editor**
2. Copiez et exécutez le contenu de `supabase_schema.sql`
3. Cela crée toutes les tables, RLS policies et données de démo

#### Activer Google OAuth
1. Supabase Dashboard → **Authentication → Providers**
2. Activer **Google** et entrer vos credentials Google Cloud
3. Mettre l'URL de callback dans Google Cloud Console

#### Activer Apple Sign In (iOS seulement)
1. Apple Developer Console → **Certificates, IDs & Profiles**
2. Activer Sign In with Apple pour votre App ID
3. Configurer dans Supabase → Authentication → Providers → Apple

### 4. Configurer Stripe

```bash
# Les clés sont dans lib/services/payment_service.dart
# Remplacez par vos vraies clés Stripe
```

#### Déployer la Edge Function Stripe
```bash
# Installer Supabase CLI
npm install -g supabase

# Se connecter
supabase login

# Définir le secret Stripe
supabase secrets set STRIPE_SECRET_KEY=sk_test_YOUR_KEY

# Déployer
supabase functions deploy create-payment-intent --project-ref xenkeufhdbjaqdkqluzt
```

### 5. Configurer Firebase (Notifications)

```bash
# Installer FlutterFire CLI
dart pub global activate flutterfire_cli

# Configurer
flutterfire configure
```

### 6. Lancer l'application
```bash
flutter run
```

---

## 📁 Structure du projet

```
lib/
├── main.dart               # Point d'entrée
├── models/
│   └── models.dart         # Tous les modèles de données
├── services/
│   ├── auth_service.dart   # Authentification Supabase
│   ├── product_service.dart # Produits & catégories
│   ├── cart_service.dart   # Panier temps réel
│   ├── order_service.dart  # Commandes & tracking
│   └── payment_service.dart # Stripe
├── screens/
│   ├── auth/               # Login, Register
│   ├── home/               # Home + Shell navigation
│   ├── products/           # Liste + Détail + Card
│   ├── cart/               # Panier + Checkout
│   ├── orders/             # Commandes + Détail tracking
│   └── profile/            # Profil + Adresses
└── utils/
    ├── router.dart         # GoRouter navigation
    └── theme.dart          # Thème de l'app
```

---

## 🗄️ Tables Supabase

| Table | Description |
|-------|-------------|
| `profiles` | Profils utilisateurs (auto-créé via trigger) |
| `categories` | Catégories de produits |
| `products` | Catalogue produits |
| `product_variants` | Variantes (taille, couleur...) |
| `product_reviews` | Avis clients |
| `wishlist` | Favoris |
| `cart_items` | Articles du panier |
| `orders` | Commandes |
| `order_items` | Articles commandés |
| `order_tracking` | Historique de suivi |
| `notifications` | Notifications utilisateurs |
| `addresses` | Adresses de livraison |
| `coupons` | Codes promo |

---

## 🔐 Variables Supabase

```
SUPABASE_URL=https://vbycpgtpddsjzaqxftvi.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

---

## 📦 Packages principaux

| Package | Usage |
|---------|-------|
| `supabase_flutter` | Backend & Auth |
| `flutter_riverpod` | State management |
| `go_router` | Navigation |
| `flutter_stripe` | Paiement Stripe |
| `google_sign_in` | Auth Google |
| `sign_in_with_apple` | Auth Apple |
| `cached_network_image` | Images cachées |
| `firebase_messaging` | Push notifications |

---

## 💡 Prochaines étapes

- [ ] Ajouter les avis/notes produits
- [ ] Système de coupons/réductions
- [ ] Chat support client
- [ ] Tableau de bord admin
- [ ] Internationalisation (i18n)
