
import type { Request, Response } from "express";
import { StockVersionConflictError } from "../models/product_model.js";
import { ProductService } from "../services/product_service.js";
import { SocketService } from "../services/socket_service.js";

export class ProductController {
  public static async ioGetProductArray(req: Request, res: Response): Promise<void> {
    try {
      const filter = req.body.filter || req.body || req.query || {};
      const productArray = await ProductService.getProductArray({
        filter: filter,
      });

      res.status(200).json({
        success: true,
        data: productArray,
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to retrieve products";

      res.status(500).json({
        success: false,
        message: message,
      });
    }
  }

  public static async ioGetProductPage(req: Request, res: Response): Promise<void> {
    try {
      const page = Number(req.body.page ?? 1);
      const pageSize = Number(req.body.pageSize ?? 20);
      const filter = req.body.filter || {};

      if (!Number.isInteger(page) || page < 1) {
        res.status(400).json({
          success: false,
          message: "Page number must be a positive whole number",
        });
        return;
      }

      if (
        !Number.isInteger(pageSize) ||
        pageSize < 1 ||
        pageSize > 50
      ) {
        res.status(400).json({
          success: false,
          message: "Page size must be between 1 and 50",
        });
        return;
      }

      const productPage = await ProductService.getProductPage({
        filter: filter,
        page: page,
        pageSize: pageSize,
      });

      res.status(200).json({
        success: true,
        data: productPage.productArray,
        pagination: {
          totalProducts: productPage.totalProducts,
          currentPage: productPage.currentPage,
          totalPages: productPage.totalPages,
          hasMore: productPage.hasMore,
        },
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to retrieve product page";

      res.status(500).json({
        success: false,
        message: message,
      });
    }
  }

  public static async ioGetProductById(req: Request, res: Response): Promise<void> {
    try {
      const productId = req.body.productQuery?.productId || req.params.productId || "";

      if (!productId) {
        res.status(400).json({
          success: false,
          message: "Product ID is required",
        });
        return;
      }

      const product = await ProductService.getProductById({
        productId: productId,
      });

      if (!product) {
        res.status(404).json({
          success: false,
          message: "Product not found",
        });
        return;
      }

      res.status(200).json({
        success: true,
        data: product,
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to retrieve product";

      res.status(500).json({
        success: false,
        message: message,
      });
    }
  }

  public static async ioCreateProduct(req: Request, res: Response): Promise<void> {
    try {
      const productInput = req.body.product || req.body;
      const product = await ProductService.createProduct({
        product: productInput,
      });
      SocketService.emitCatalogueUpdated({
        productId: product.productId,
        changeType: "created",
        stockVersion: product.stockVersion
      });
      res.status(201).json({
        success: true,
        message: "Product created successfully",
        data: product,
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to create product";

      res.status(400).json({
        success: false,
        message: message,
      });
    }
  }

  public static async ioUpdateProduct(req: Request, res: Response): Promise<void> {
    try {
      const updatePayload = req.body.productUpdate || req.body;
      const productId = updatePayload.productId || req.params.productId;
      const updateData = updatePayload.updateData || updatePayload;

      if (!productId) {
        res.status(400).json({
          success: false,
          message: "Product ID is required",
        });
        return;
      }
      const product = await ProductService.updateProduct({
        productId: productId,
        updateData: updateData,
        expectedStockVersion: updatePayload.expectedStockVersion,
      });

      if (!product) {
        res.status(404).json({
          success: false,
          message: "Product not found",
        });
        return;
      }
      SocketService.emitCatalogueUpdated({
        productId: product.productId,
        changeType: "updated",
        stockVersion: product.stockVersion
      });
      res.status(200).json({
        success: true,
        message: "Product updated successfully",
        data: product,
      });
    } catch (error: unknown) {
      if (error instanceof StockVersionConflictError) {
        res.status(409).json({
          success: false,
          message: error.message,
        });
        return;
      }

      const message = error instanceof Error
        ? error.message
        : "Failed to update product";

      res.status(400).json({
        success: false,
        message: message,
      });
    }
  }

  public static async ioDeleteProduct(req: Request, res: Response): Promise<void> {
    try {
      const productId = req.body.productQuery?.productId || req.params.productId || "";

      if (!productId) {
        res.status(400).json({
          success: false,
          message: "Product ID is required",
        });
        return;
      }
      const product = await ProductService.deleteProduct({
        productId: productId,
      });

      if (!product) {
        res.status(404).json({
          success: false,
          message: "Product not found",
        });
        return;
      }
      SocketService.emitCatalogueUpdated({
        productId: product.productId,
        changeType: "deleted"
      });
      res.status(200).json({
        success: true,
        message: "Product deleted successfully",
        data: product,
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to delete product";

      res.status(500).json({
        success: false,
        message: message,
      });
    }
  }
  public static async ioReorderProductArray(
    req: Request,
    res: Response,
  ): Promise<void> {
    try {
      const productIdArray = req.body.productIdArray;

      const isReordered = await ProductService.reorderProductArray({
        productIdArray: productIdArray,
      });

      if (!isReordered) {
        res.status(400).json({
          success: false,
          message: "Product order is incomplete or contains invalid products",
        });
        return;
      }

      SocketService.emitCatalogueUpdated({
        changeType: "reordered",
      });

      res.status(200).json({
        success: true,
        message: "Product order updated successfully",
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to reorder products";

      res.status(400).json({
        success: false,
        message: message,
      });
    }
  }
  public static async ioUploadPicture(req: Request, res: Response): Promise<void> {
    if (!req.file) {
      res.status(400).json({
        success: false,
        message: "No picture file provided",
      });
      return;
    }

    try {
      const pictureData = await ProductService.uploadProductPicture({
        productName: String(req.body.productName || ""),
        uploadSessionId: String(req.body.uploadSessionId || ""),
        temporaryFilePath: req.file.path,
      });

      res.status(201).json({
        success: true,
        data: pictureData,
      });
    }catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to upload picture";

      const validationMessageArray = [
        "Product name and upload session ID are required",
        "Invalid upload session ID",
        "Invalid product name",
        "Unsupported image format"
      ];

      if (validationMessageArray.includes(message)) {
        res.status(400).json({
          success: false,
          message: message
        });
        return;
      }

      console.error("Product picture upload failed:", error);

      res.status(500).json({
        success: false,
        message: "Failed to upload product picture"
      });
    }
  }
}
