
import cors from "cors";
import express from "express";
import path from "node:path";
import route from "./route.js";
import multer from "multer";
const app = express();

app.set("trust proxy", process.env.TRUSTED_PROXY_IP || false);

app.use(cors());
app.use(express.json({ limit: "1mb" }));
app.use(express.urlencoded({ extended: true, limit: "1mb" }));
const uploadDirPath = path.join(process.cwd(), "uploads");
const productImageDirPath = path.join(
  process.cwd(),
  "frontend_assets",
  "images",
  "products"
);

app.use("/uploads", express.static(uploadDirPath));
app.use("/assets/images/products", express.static(productImageDirPath));

app.use(route);
app.use(function (error: unknown, req: express.Request, res: express.Response, next: express.NextFunction): void {
  if (res.headersSent) {
    next(error);
    return;
  }

  if (error instanceof multer.MulterError) {
    let statusCode = 400;
    let message = "Invalid file upload";

    if (error.code === "LIMIT_FILE_SIZE") {
      statusCode = 413;
      message = "File size must not exceed 5 MB";
    }

    if (error.code === "LIMIT_FILE_COUNT" || error.code === "LIMIT_UNEXPECTED_FILE") {
      statusCode = 400;
      message = "Only one picture file is allowed";
    }

    res.status(statusCode).json({
      success: false,
      message: message
    });
    return;
  }

  if (error instanceof Error && error.message === "Unsupported image format") {
    res.status(400).json({
      success: false,
      message: "Only JPEG, PNG and WebP images are allowed"
    });
    return;
  }

  console.error("Unhandled request error:", error);

  res.status(500).json({
    success: false,
    message: "Internal server error"
  });
});
export default app;
