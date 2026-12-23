
import fs from "node:fs";
import path from "node:path";
import sharp from "sharp";

import { CartModel } from "../models/cart_model.js";
import {
  ProductModel,
  type IProduct,
  type IProductInput,
  type IProductFilterQuery,
} from "../models/product_model.js";

export class ProductService {
  private static ioValidatePrice(price: number | undefined): void {
    if (
      price === undefined ||
      typeof price !== "number" ||
      !Number.isFinite(price) ||
      price < 0
    ) {
      throw new Error("Product price must be a finite non-negative number");
    }
  }
  private static ioValidateCategory(category: string | undefined): void {
    if (category !== "dress" && category !== "slipper") {
      throw new Error("Product category must be 'dress' or 'slipper'");
    }
  }

  private static ioValidateGender(gender: string | undefined): void {
    if (
      gender !== "men" &&
      gender !== "women" &&
      gender !== "kids"
    ) {
      throw new Error("Product gender must be 'men', 'women', or 'kids'");
    }
  }

  private static ioValidatePictures(pictureArray: string[] | undefined): void {
    if (pictureArray && pictureArray.length > 4) {
      throw new Error("A product can have at most four pictures");
    }
  }

  private static ioValidateStock(stockArray: unknown): void {
    if (!Array.isArray(stockArray) || stockArray.length === 0) {
      throw new Error("At least one size stock is required");
    }

    const sizeNameArray: string[] = [];

    for (const item of stockArray) {
      if (
        !item ||
        typeof item !== "object" ||
        Array.isArray(item)
      ) {
        throw new Error("Every stock entry must be an object");
      }

      const stockItem = item as {
        size?: unknown;
        quantity?: unknown;
      };

      if (
        typeof stockItem.size !== "string" ||
        !stockItem.size.trim()
      ) {
        throw new Error("Size name is required for all stock entries");
      }

      const normalizedSize = stockItem.size.trim().toLowerCase();

      if (sizeNameArray.includes(normalizedSize)) {
        throw new Error("Duplicate product sizes are not allowed");
      }

      sizeNameArray.push(normalizedSize);

      if (
        typeof stockItem.quantity !== "number" ||
        !Number.isInteger(stockItem.quantity) ||
        stockItem.quantity < 0
      ) {
        throw new Error(
          "Stock quantity must be a non-negative whole number",
        );
      }
    }
  }

  public static async uploadProductPicture(uploadData: {
    productName: string;
    uploadSessionId: string;
    temporaryFilePath: string;
  }): Promise<{ pictureUrl: string }> {
    const temporaryFilePath = uploadData.temporaryFilePath;

    try {
      const productName = uploadData.productName.trim();
      const uploadSessionId = uploadData.uploadSessionId.trim();

      if (!productName || !uploadSessionId) {
        throw new Error("Product name and upload session ID are required");
      }

      if (!/^[a-zA-Z0-9_-]{1,100}$/.test(uploadSessionId)) {
        throw new Error("Invalid upload session ID");
      }

      if (!temporaryFilePath) {
        throw new Error("No picture file provided");
      }

      const folderName = productName
        .normalize("NFKD")
        .replace(/[\u0300-\u036f]/g, "")
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, "_")
        .replace(/^_+|_+$/g, "")
        .slice(0, 80);

      if (!folderName) {
        throw new Error("Invalid product name");
      }

      const productDirPath = path.join(
        process.cwd(),
        "uploads",
        "products",
        folderName,
      );

      await fs.promises.mkdir(productDirPath, { recursive: true });

      const existingFileArray = await fs.promises.readdir(productDirPath);
      let imageIndex = 1;

      while (
        existingFileArray.includes("image_" + imageIndex + ".png") ||
        existingFileArray.includes("image_" + imageIndex + ".jpg") ||
        existingFileArray.includes("image_" + imageIndex + ".jpeg")
      ) {
        imageIndex++;
      }

      const fileName = "image_" + imageIndex + ".png";
      const filePath = path.join(productDirPath, fileName);
      const imageBuffer = await fs.promises.readFile(temporaryFilePath);

      const imageOptions = {
        limitInputPixels: 50000000,
        failOn: "error" as const
      };

      let imageMetadata;

      try {
        imageMetadata = await sharp(
          imageBuffer,
          imageOptions
        ).metadata();
      } catch (error: unknown) {
        if (
          error instanceof Error &&
          error.message.includes("unsupported image format")
        ) {
          throw new Error("Unsupported image format");
        }

        throw error;
      }

      if (
        imageMetadata.format !== "jpeg" &&
        imageMetadata.format !== "png" &&
        imageMetadata.format !== "webp"
      ) {
        throw new Error("Unsupported image format");
      }

      await sharp(imageBuffer, imageOptions)
        .rotate()
        .resize(420, 420, {
          fit: "inside",
          withoutEnlargement: true,
        })
        .extend({
          top: 40,
          bottom: 40,
          left: 40,
          right: 40,
          background: {
            r: 255,
            g: 245,
            b: 249,
            alpha: 1,
          },
        })
        .png()
        .toFile(filePath);

      return {
        pictureUrl: "/uploads/products/" + folderName + "/" + fileName,
      };
    } finally {
      if (temporaryFilePath && fs.existsSync(temporaryFilePath)) {
        await fs.promises.unlink(temporaryFilePath).catch(function (): void {});
      }
    }
  }

  public static async getProductArray(filterData: {
    filter?: IProductFilterQuery;
  }): Promise<IProduct[]> {
    const productArray = await ProductModel.getProductArray(filterData);
    return productArray;
  }

  public static async getProductPage(pageData: {
    filter?: IProductFilterQuery;
    page: number;
    pageSize: number;
  }): Promise<{
    productArray: IProduct[];
    totalProducts: number;
    currentPage: number;
    totalPages: number;
    hasMore: boolean;
  }> {
    if (!Number.isInteger(pageData.page) || pageData.page < 1) {
      throw new Error("Page number must be a positive whole number");
    }

    if (
      !Number.isInteger(pageData.pageSize) ||
      pageData.pageSize < 1 ||
      pageData.pageSize > 50
    ) {
      throw new Error("Page size must be between 1 and 50");
    }

    const productPage = await ProductModel.getProductPage({
      filter: pageData.filter,
      page: pageData.page,
      pageSize: pageData.pageSize,
    });

    return productPage;
  }
  public static async reorderProductArray(orderData: {
    productIdArray: string[];
  }): Promise<boolean> {
    if (!Array.isArray(orderData.productIdArray)) {
      throw new Error("Product ID array is required");
    }

    const productIdArray: string[] = [];

    for (const productId of orderData.productIdArray) {
      if (typeof productId !== "string" || !productId.trim()) {
        throw new Error("Invalid product ID in reorder request");
      }

      const trimmedId = productId.trim();

      if (productIdArray.includes(trimmedId)) {
        throw new Error("Duplicate product IDs are not allowed");
      }

      productIdArray.push(trimmedId);
    }

    const isReordered = await ProductModel.reorderProductArray({
      productIdArray: productIdArray,
    });

    return isReordered;
  }
  public static async getProductById(productQuery: {
    productId: string;
  }): Promise<IProduct | null> {
    const trimmedId = productQuery.productId
      ? productQuery.productId.trim()
      : "";

    if (!trimmedId) {
      throw new Error("Product ID is required");
    }

    const product = await ProductModel.getProductById({
      productId: trimmedId,
    });

    return product;
  }


  public static async createProduct(productData: {
    product: IProductInput;
  }): Promise<IProduct> {
    if (
      !productData ||
      typeof productData !== "object" ||
      Array.isArray(productData)
    ) {
      throw new Error("Product request data must be an object");
    }

    const product = productData.product;

    if (
      !product ||
      typeof product !== "object" ||
      Array.isArray(product)
    ) {
      throw new Error("Product data must be an object");
    }

    if (
      typeof product.name !== "string" ||
      !product.name.trim()
    ) {
      throw new Error("Product name must be a non-empty string");
    }

    if (
      typeof product.category !== "string" ||
      (product.category !== "dress" && product.category !== "slipper")
    ) {
      throw new Error("Product category must be 'dress' or 'slipper'");
    }

    if (typeof product.gender !== "string") {
      throw new Error("Product gender is invalid");
    }

    ProductService.ioValidateGender(product.gender);
    ProductService.ioValidatePrice(product.price);

    if (!Array.isArray(product.pictureArray)) {
      throw new Error("Product pictures must be an array of strings");
    }

    for (const picture of product.pictureArray) {
      if (typeof picture !== "string") {
        throw new Error("Product pictures must be an array of strings");
      }
    }

    ProductService.ioValidatePictures(product.pictureArray);
    ProductService.ioValidateStock(product.stockArray);

    if (
      product.description !== undefined &&
      typeof product.description !== "string"
    ) {
      throw new Error("Product description must be a string");
    }

    const createdProduct = await ProductModel.createProduct({
      product: {
        name: product.name.trim(),
        category: product.category,
        gender: product.gender,
        price: product.price,
        pictureArray: product.pictureArray,
        stockArray: product.stockArray,
        description: product.description ? product.description.trim() : "",
      },
    });

    return createdProduct;
  }



  public static async updateProduct(productUpdate: {
    productId: string;
    updateData: Partial<IProductInput>;
    expectedStockVersion?: number;
  }): Promise<IProduct | null> {
    const trimmedId = typeof productUpdate.productId === "string"
      ? productUpdate.productId.trim()
      : "";

    if (!trimmedId) {
      throw new Error("Product ID is required");
    }

    const updateData = productUpdate.updateData;

    if (
      !updateData ||
      typeof updateData !== "object" ||
      Array.isArray(updateData)
    ) {
      throw new Error("Product update data must be an object");
    }

    const allowedFieldArray = [
      "name",
      "category",
      "gender",
      "price",
      "pictureArray",
      "stockArray",
      "description",
    ];

    const receivedFieldArray = Object.keys(updateData);

    for (const field of receivedFieldArray) {
      if (!allowedFieldArray.includes(field)) {
        throw new Error("Unsupported product update field: " + field);
      }
    }

    if (receivedFieldArray.length === 0) {
      throw new Error("At least one product field must be updated");
    }

    const sanitizedUpdateData: Partial<IProductInput> = {};

    if (updateData.name !== undefined) {
      if (
        typeof updateData.name !== "string" ||
        !updateData.name.trim()
      ) {
        throw new Error("Product name must be a non-empty string");
      }

      sanitizedUpdateData.name = updateData.name.trim();
    }

    if (updateData.category !== undefined) {
      ProductService.ioValidateCategory(updateData.category);
      sanitizedUpdateData.category = updateData.category;
    }

    if (updateData.gender !== undefined) {
      ProductService.ioValidateGender(updateData.gender);
      sanitizedUpdateData.gender = updateData.gender;
    }

    if (updateData.price !== undefined) {
      ProductService.ioValidatePrice(updateData.price);
      sanitizedUpdateData.price = updateData.price;
    }

    if (updateData.pictureArray !== undefined) {
      if (!Array.isArray(updateData.pictureArray)) {
        throw new Error("Product pictures must be an array of strings");
      }

      let hasInvalidPicture = false;

      for (const picture of updateData.pictureArray) {
        if (typeof picture !== "string") {
          hasInvalidPicture = true;
          break;
        }
      }

      if (hasInvalidPicture) {
        throw new Error("Product pictures must be an array of strings");
      }

      ProductService.ioValidatePictures(updateData.pictureArray);
      sanitizedUpdateData.pictureArray = updateData.pictureArray;
    }

    if (updateData.stockArray !== undefined) {
      ProductService.ioValidateStock(updateData.stockArray);

      if (
        productUpdate.expectedStockVersion === undefined ||
        !Number.isInteger(productUpdate.expectedStockVersion) ||
        productUpdate.expectedStockVersion < 0
      ) {
        throw new Error(
          "A valid expected stock version is required when updating stock",
        );
      }

      sanitizedUpdateData.stockArray = updateData.stockArray;
    }

    if (updateData.description !== undefined) {
      if (typeof updateData.description !== "string") {
        throw new Error("Product description must be a string");
      }

      sanitizedUpdateData.description = updateData.description.trim();
    }

    const updatedProduct = await ProductModel.updateProduct({
      productId: trimmedId,
      updateData: sanitizedUpdateData,
      expectedStockVersion: productUpdate.expectedStockVersion,
    });

    return updatedProduct;
  }


  public static async deleteProduct(productQuery: {
    productId: string;
  }): Promise<IProduct | null> {
    const trimmedId = productQuery.productId
      ? productQuery.productId.trim()
      : "";

    if (!trimmedId) {
      throw new Error("Product ID is required");
    }

    const deletedProduct = await ProductModel.deleteProduct({
      productId: trimmedId,
    });

    if (deletedProduct) {
      try {
        await CartModel.removeProductReferences({
          productId: deletedProduct.productId,
        });
      } catch (error) {
        console.log("Failed to remove deleted product references:", error);
      }
    }

    return deletedProduct;
  }
}
