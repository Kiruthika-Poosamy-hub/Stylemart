
import { Router } from "express";
import multer from "multer";
import path from "node:path";
import fs from "node:fs";
import { randomUUID } from "node:crypto";

import { SystemController } from "./controllers/system_controller.js";
import { AuthController } from "./controllers/auth_controller.js";
import { ProductController } from "./controllers/product_controller.js";
import { CartController } from "./controllers/cart_controller.js";
import { OrderController } from "./controllers/order_controller.js";
import { ReviewController } from "./controllers/review_controller.js";
import { PerformanceController } from "./controllers/performance_controller.js";
import { SeedController } from "./controllers/seed_controller.js";
import { AuthMiddleware } from "./middleware/auth_middleware.js";
import { CustomerController } from "./controllers/customer_controller.js";
import { UserController } from "./controllers/user_controller.js";

const temporaryUploadDirPath = path.join(
  process.cwd(),
  "temporary_uploads"
);

if (!fs.existsSync(temporaryUploadDirPath)) {
  fs.mkdirSync(temporaryUploadDirPath, { recursive: true });
}

const uploadStorage = multer.diskStorage({
  destination: function (ioReq, ioFile, ioCallback): void {
    ioCallback(null, temporaryUploadDirPath);
  },
  filename: function (ioReq, ioFile, ioCallback): void {
    const ext = path.extname(ioFile.originalname) || ".png";
    ioCallback(null, "temporary_" + randomUUID() + ext);
  }
});

const upload = multer({
  storage: uploadStorage,
  limits: {
    fileSize: 5 * 1024 * 1024,
    files: 1
  },
  fileFilter: function (ioReq, ioFile, ioCallback): void {
    const allowedMimeTypeArray = [
      "image/jpeg",
      "image/png",
      "image/webp"
    ];

    if (!allowedMimeTypeArray.includes(ioFile.mimetype)) {
      ioCallback(new Error("Unsupported image format"));
      return;
    }

    ioCallback(null, true);
  }
});

const route = Router();

// System
route.get("/health_check", SystemController.ioHealthCheck);

route.post(
  "/seed_initial_data",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  SeedController.ioSeedInitialData
);

// Auth & OTP
route.post("/generate_otp", AuthController.ioGenerateOtp);
route.post("/verify_otp", AuthController.ioVerifyOtp);

route.post(
  "/get_sms_outbox",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  AuthController.ioGetSmsOutbox
);

// User Profile
route.post(
  "/get_user_profile",
  AuthMiddleware.ioRequireAuthenticated,
  UserController.ioGetUserProfile
);

route.post(
  "/update_user_profile",
  AuthMiddleware.ioRequireAuthenticated,
  UserController.ioUpdateUserProfile
);

// Public product catalogue
route.post(
  "/get_product_array",
  ProductController.ioGetProductArray
);
route.post(
  "/get_product_page",
  ProductController.ioGetProductPage
);
route.post(
  "/get_product_by_id",
  ProductController.ioGetProductById
);

// Administrator product management
route.post(
  "/create_product",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  ProductController.ioCreateProduct
);

route.post(
  "/update_product",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  ProductController.ioUpdateProduct
);

route.post(
  "/delete_product",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  ProductController.ioDeleteProduct
);
route.post(
  "/reorder_product_array",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  ProductController.ioReorderProductArray
);
route.post(
  "/upload_picture",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  upload.single("picture"),
  ProductController.ioUploadPicture
);

// Profile Picture Upload
route.post(
  "/upload_profile_picture",
  AuthMiddleware.ioRequireAuthenticated,
  upload.single("picture"),
  UserController.ioUploadProfilePicture
);

// Cart & Wishlist
route.post(
  "/get_cart",
  AuthMiddleware.ioRequireAuthenticated,
  CartController.ioGetCart
);

route.post(
  "/add_to_cart",
  AuthMiddleware.ioRequireAuthenticated,
  CartController.ioAddToCart
);

route.post(
  "/update_cart_item",
  AuthMiddleware.ioRequireAuthenticated,
  CartController.ioUpdateCartItem
);

route.post(
  "/remove_from_cart",
  AuthMiddleware.ioRequireAuthenticated,
  CartController.ioRemoveFromCart
);

route.post(
  "/add_to_wishlist",
  AuthMiddleware.ioRequireAuthenticated,
  CartController.ioAddToWishlist
);

route.post(
  "/remove_from_wishlist",
  AuthMiddleware.ioRequireAuthenticated,
  CartController.ioRemoveFromWishlist
);

route.post(
  "/move_wishlist_to_cart",
  AuthMiddleware.ioRequireAuthenticated,
  CartController.ioMoveWishlistToCart
);

route.post(
  "/clear_cart",
  AuthMiddleware.ioRequireAuthenticated,
  CartController.ioClearCart
);

// Orders
route.post(
  "/place_order",
  AuthMiddleware.ioRequireAuthenticated,
  OrderController.ioPlaceOrder
);

route.post(
  "/get_order_by_id",
  AuthMiddleware.ioRequireAuthenticated,
  OrderController.ioGetOrderById
);

route.post(
  "/get_user_order_array",
  AuthMiddleware.ioRequireAuthenticated,
  OrderController.ioGetUserOrderArray
);

route.post(
  "/get_all_order_array",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  OrderController.ioGetAllOrderArray
);

route.post(
  "/update_order_status",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  OrderController.ioUpdateOrderStatus
);

route.post(
  "/cancel_order",
  AuthMiddleware.ioRequireAuthenticated,
  OrderController.ioCancelOrder
);

// Customer Management
route.post(
  "/get_customer_array",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  CustomerController.ioGetCustomerArray
);

// Ratings & Reviews
route.post(
  "/create_review",
  AuthMiddleware.ioRequireAuthenticated,
  ReviewController.ioCreateReview
);

route.post(
  "/get_product_review_array",
  ReviewController.ioGetProductReviewArray
);

// Performance
route.post(
  "/get_performance_report",
  AuthMiddleware.ioRequireAuthenticated,
  AuthMiddleware.ioRequireAdmin,
  PerformanceController.ioGetPerformanceReport
);

export default route;
