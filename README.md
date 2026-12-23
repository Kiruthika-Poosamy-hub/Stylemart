# StyleMart

StyleMart is a full-stack fashion shopping application built using Flutter, Dart, Node.js, Express, TypeScript and MongoDB.

It provides an online shopping experience for men's, women's and kids' clothing and footwear, with separate customer and administrator functionality.

## Features

### Customer
- OTP-based authentication
- Browse products for men, women and kids
- Product filtering and pagination
- Shopping cart and wishlist
- Size-based product selection
- Order placement, history and cancellation
- Product ratings and reviews
- User profile management
- Profile picture uploads
- Real-time updates using Socket.IO

### Administrator
- Create, update, delete and reorder products
- Upload product images
- Manage customers and orders
- Update order status
- View ratings and reviews
- View performance reports
- View SMS outbox

## Application Screenshots

### Customer App

<p align="center">
  <img src="frontend/assets/screenshots/1_splash_screen.jpeg" width="180" alt="Splash Screen">
  <img src="frontend/assets/screenshots/2_login_screen.jpeg" width="180" alt="Login Screen">
  <img src="frontend/assets/screenshots/3_home_screen.jpeg" width="180" alt="Home Screen">
</p>

<p align="center">
  <img src="frontend/assets/screenshots/4_product_screen.jpeg" width="180" alt="Product Screen">
  <img src="frontend/assets/screenshots/5_cart_screen.jpeg" width="180" alt="Cart Screen">
  <img src="frontend/assets/screenshots/6_wishlist_screen.jpeg" width="180" alt="Wishlist Screen">
</p>

<p align="center">
  <img src="frontend/assets/screenshots/7_profile_screen.jpeg" width="180" alt="Profile Screen">
  <img src="frontend/assets/screenshots/8_orders_screen.jpeg" width="180" alt="Orders Screen">
  <img src="frontend/assets/screenshots/9_checkout_screen.jpeg" width="180" alt="Checkout Screen">
</p>

### Administrator Panel

<p align="center">
  <img src="frontend/assets/screenshots/10_admin_screen.jpeg" width="180" alt="Admin Screen">
  <img src="frontend/assets/screenshots/11_order_detail_screen.jpeg" width="180" alt="Order Details">
  <img src="frontend/assets/screenshots/12_performance_screen.jpeg" width="180" alt="Performance Screen">
  <img src="frontend/assets/screenshots/13_stock_screen.jpeg" width="180" alt="Stock Management">
</p>

## Technology Stack

- Frontend: Flutter and Dart
- Backend: Node.js, Express and TypeScript
- Database: MongoDB and Mongoose
- State management: Provider
- API communication: Dio
- Real-time communication: Socket.IO
- Session storage: SharedPreferences
- Image processing: Sharp
- Authentication: JWT and OTP

## Project Structure

- `frontend/` - Flutter application
- `backend/src/` - Backend source code
- `backend/uploads/` - Uploaded images
- `backend/package.json` - Backend dependencies
- `README.md` - Project documentation

## Prerequisites

- Flutter SDK
- Dart SDK
- Node.js and npm
- MongoDB
- Android Studio or another supported Flutter development environment

## Backend Setup

1. Open a terminal in the `backend/` directory.
2. Install dependencies: `npm ci`.
3. Copy `.env.example` to `.env`.
4. Configure `MONGO_URI` and a secure `JWT_SECRET` of at least 32 characters.
5. Start MongoDB.
6. Run `npm run dev`.

The backend uses port `5000` by default.

For local MongoDB, use:
`mongodb://localhost:27017/shopping_mart`

Health check: http://localhost:5000/health_check
**Database note:** The startup seed does not create the complete product catalogue in a new database. Products must be added separately for a complete demonstration.

## Docker Setup

The supplied Docker Compose configuration expects an existing external network named `shopping_mart_backend_default` and an existing MongoDB container named `shopping_mart_db`.

The backend container uses port `5000`, mapped to host port `5003`.

Docker MongoDB connection:
`mongodb://shopping_mart_db:27017/shopping_mart`

Run Docker Compose from `backend/`:

`docker compose up -d --build`

## Frontend Setup

1. Open the frontend directory.
2. Run `flutter pub get`.
3. Start the application using `flutter run`.

## API Configuration

The default Android emulator API URL is:

`http://10.0.2.2:5003`

For a backend running directly on host port 5000, use:

`flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000`

For a physical device, use your computer local network IP address and the backend exposed port.

## API Modules

- Authentication and OTP verification
- User profiles
- Product catalogue and administration
- Cart and wishlist
- Order management
- Customer management
- Product ratings and reviews
- Performance reports

## Image Storage

Product and profile images are stored in the backend `uploads/` directory and served through `/uploads`.

## Development Validation

Backend:

- `npx tsc --noEmit`
- `npm run build`
- `npm audit`

Frontend:

- `flutter analyze`
- `flutter test`

## Security

- Keep `.env` files out of version control.
- Use a strong JWT secret.
- Never publish database dumps, customer records, OTPs or authentication tokens.
- Use a separate development database for testing.

## License

No license has been specified yet. All rights remain with their respective copyright holders unless a license is added.
