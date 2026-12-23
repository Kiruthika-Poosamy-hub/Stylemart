import mongoose, { Schema } from "mongoose";
import { randomUUID } from "node:crypto";

export type ProductGender = "men" | "women" | "kids";
export type ProductCategory = "dress" | "slipper";

export interface IProductStock {
  size: string;
  quantity: number;
}

export interface IProduct {
  productId: string;
  name: string;
  category: ProductCategory;
  gender: ProductGender;
  price: number;
  pictureArray: string[];
  stockArray: IProductStock[];
  stockVersion?: number;
  displayOrder?: number;
  restoredStockOperationArray?: string[];
  description: string;
  ratingAverage: number;
  ratingCount: number;
  demoRatingAverage: number;
  demoRatingCount: number;
  createdAt: Date;
  updatedAt: Date;
}

export interface IProductInput {
  name: string;
  category: ProductCategory;
  gender: ProductGender;
  price: number;
  pictureArray: string[];
  stockArray: IProductStock[];
  description?: string;
}

export interface IProductFilterQuery {
  category?: string;
  gender?: string;
  size?: string;
  minPrice?: number;
  maxPrice?: number;
  searchKeyword?: string;
  priceRange?: string;
}

export class StockVersionConflictError extends Error {
  constructor() {
    super(
      "Stock changed because another operation updated it. Please refresh and try again.",
    );
    this.name = "StockVersionConflictError";
  }
}

const productSchema = new Schema<IProduct>(
  {
    productId: {
      type: String,
      required: true,
      unique: true,
      default: function (): string {
        return randomUUID().toString();
      },
    },
    name: {
      type: String,
      required: true,
      trim: true,
    },
    category: {
      type: String,
      required: true,
      enum: ["dress", "slipper"],
    },
    gender: {
      type: String,
      required: true,
      enum: ["men", "women", "kids"],
    },
    price: {
      type: Number,
      required: true,
      min: 0,
    },
    pictureArray: {
      type: [String],
      default: [],
      validate: {
        validator: function (pictureArray: string[]): boolean {
          return pictureArray.length <= 4;
        },
        message: "A product can have at most four pictures",
      },
    },
    stockArray: {
      type: [
        {
          size: {
            type: String,
            required: true,
          },
          quantity: {
            type: Number,
            required: true,
            min: 0,
            validate: {
              validator: Number.isInteger,
              message: "Stock quantity must be a whole number",
            },
          },
        },
      ],
      default: [],
    },
    displayOrder: {
      type: Number,
      min: 0,
    },
    stockVersion: {
      type: Number,
      default: 0,
      min: 0,
    },
    restoredStockOperationArray: {
      type: [String],
      default: [],
    },
    description: {
      type: String,
      default: "",
    },
    ratingAverage: {
      type: Number,
      default: 0,
    },
    ratingCount: {
      type: Number,
      default: 0,
    },
    demoRatingAverage: {
      type: Number,
      default: 0,
    },
    demoRatingCount: {
      type: Number,
      default: 0,
    },
  },
  {
    timestamps: true,
    collection: "product",
  },
);

// Product catalogue query indexes
productSchema.index(
  {
    category: 1,
    gender: 1,
    createdAt: -1,
  },
  {
    name: "category_gender_created_at",
  },
);

productSchema.index(
  {
    gender: 1,
    createdAt: -1,
  },
  {
    name: "gender_created_at",
  },
);

productSchema.index(
  {
    createdAt: -1,
  },
  {
    name: "created_at_product",
  },
);

productSchema.index(
  {
    category: 1,
    createdAt: -1,
  },
  {
    name: "category_created_at",
  },
);

const productMongooseModel: mongoose.Model<IProduct> =
  (mongoose.models.Product as mongoose.Model<IProduct>) ||
  mongoose.model<IProduct>("Product", productSchema);

export class ProductModel {
  public static async getProductArray(filterData: {
    filter?: IProductFilterQuery;
  }): Promise<IProduct[]> {
    const query: Record<string, unknown> = {};
    const filter = filterData.filter;

    if (filter) {
      if (filter.category && filter.category.trim().length > 0) {
        query.category = filter.category.trim().toLowerCase();
      }

      if (filter.gender && filter.gender.trim().length > 0) {
        query.gender = filter.gender.trim().toLowerCase();
      }

      if (filter.size && filter.size.trim().length > 0) {
        query.stockArray = {
          $elemMatch: {
            size: filter.size.trim(),
            quantity: { $gt: 0 },
          },
        };
      }

      const priceFilter: Record<string, number> = {};

      if (filter.minPrice !== undefined && filter.minPrice >= 0) {
        priceFilter.$gte = filter.minPrice;
      }

      if (filter.maxPrice !== undefined && filter.maxPrice > 0) {
        priceFilter.$lte = filter.maxPrice;
      }

      if (Object.keys(priceFilter).length > 0) {
        query.price = priceFilter;
      }

      if (filter.searchKeyword && filter.searchKeyword.trim().length > 0) {
        query.name = {
          $regex: filter.searchKeyword.trim(),
          $options: "i",
        };
      }
    }

    const productArray = await productMongooseModel
      .find(query)
      .sort({ displayOrder: 1, createdAt: -1 })
      .lean<IProduct[]>()
      .exec();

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
    const query: Record<string, unknown> = {};
    const filter = pageData.filter;

    if (filter) {
      if (filter.category && filter.category.trim().length > 0) {
        query.category = filter.category.trim().toLowerCase();
      }

      if (filter.gender && filter.gender.trim().length > 0) {
        query.gender = filter.gender.trim().toLowerCase();
      }

      if (filter.size && filter.size.trim().length > 0) {
        query.stockArray = {
          $elemMatch: {
            size: filter.size.trim(),
            quantity: { $gt: 0 },
          },
        };
      }

      if (filter.priceRange === "under_500") {
        query.price = { $lt: 500 };
      }

      if (filter.priceRange === "500_1000") {
        query.price = {
          $gte: 500,
          $lte: 1000,
        };
      }

      if (filter.priceRange === "above_1000") {
        query.price = { $gt: 1000 };
      }

      if (!filter.priceRange) {
        const priceFilter: Record<string, number> = {};

        if (filter.minPrice !== undefined && filter.minPrice >= 0) {
          priceFilter.$gte = filter.minPrice;
        }

        if (filter.maxPrice !== undefined && filter.maxPrice > 0) {
          priceFilter.$lte = filter.maxPrice;
        }

        if (Object.keys(priceFilter).length > 0) {
          query.price = priceFilter;
        }
      }

      if (filter.searchKeyword && filter.searchKeyword.trim().length > 0) {
        const searchKeyword = filter.searchKeyword
          .trim()
          .replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

        query.$or = [
          {
            name: {
              $regex: searchKeyword,
              $options: "i",
            },
          },
          {
            description: {
              $regex: searchKeyword,
              $options: "i",
            },
          },
        ];
      }
    }

    const searchKeyword = filter?.searchKeyword?.trim() ?? "";
    const escapedSearchKeyword = searchKeyword.replace(
      /[.*+?^${}()|[\]\\]/g,
      "\\$&",
    );
    const skipCount = (pageData.page - 1) * pageData.pageSize;

    const productArray = await productMongooseModel
      .aggregate<IProduct>([
        {
          $match: query,
        },
        {
          $addFields: {
            searchPriority: {
              $cond: [
                {
                  $regexMatch: {
                    input: { $ifNull: ["$name", ""] },
                    regex: escapedSearchKeyword,
                    options: "i",
                  },
                },
                0,
                1,
              ],
            },
          },
        },
        {
          $sort: {
            searchPriority: 1,
            displayOrder: 1,
            createdAt: -1,
          },
        },
        {
          $skip: skipCount,
        },
        {
          $limit: pageData.pageSize,
        },
        {
          $project: {
            searchPriority: 0,
          },
        },
      ])
      .exec();

    const totalProducts = await productMongooseModel
      .countDocuments(query)
      .exec();

    const totalPages = Math.ceil(totalProducts / pageData.pageSize);

    return {
      productArray: productArray,
      totalProducts: totalProducts,
      currentPage: pageData.page,
      totalPages: totalPages,
      hasMore: pageData.page < totalPages,
    };
  }

  public static async getProductById(productQuery: {
    productId: string;
  }): Promise<IProduct | null> {
    const product = await productMongooseModel
      .findOne({ productId: productQuery.productId })
      .lean<IProduct>()
      .exec();

    return product;
  }

  public static async getProductArrayByIdArray(productQuery: {
    productIdArray: string[];
  }): Promise<IProduct[]> {
    if (productQuery.productIdArray.length === 0) {
      return [];
    }

    const productArray = await productMongooseModel
      .find({
        productId: { $in: productQuery.productIdArray },
      })
      .lean<IProduct[]>()
      .exec();

    return productArray;
  }

  public static async reorderProductArray(orderData: {
    productIdArray: string[];
  }): Promise<boolean> {
    const productIdArray = orderData.productIdArray;

    const totalProductCount = await productMongooseModel
      .countDocuments()
      .exec();

    if (totalProductCount !== productIdArray.length) {
      return false;
    }

    const matchingProductCount = await productMongooseModel
      .countDocuments({ productId: { $in: productIdArray } })
      .exec();

    if (matchingProductCount !== productIdArray.length) {
      return false;
    }

    const bulkOperationArray: Parameters<
      typeof productMongooseModel.bulkWrite
    >[0] = [];

    for (let index = 0; index < productIdArray.length; index += 1) {
      bulkOperationArray.push({
        updateOne: {
          filter: { productId: productIdArray[index] },
          update: { $set: { displayOrder: index } },
        },
      });
    }

    if (bulkOperationArray.length > 0) {
      await productMongooseModel.bulkWrite(bulkOperationArray, {
        ordered: true,
      });
    }

    return true;
  }

  public static async createProduct(productData: {
    product: IProductInput;
  }): Promise<IProduct> {
    const lastProduct = await productMongooseModel
      .findOne()
      .sort({ displayOrder: -1, createdAt: -1 })
      .select({ displayOrder: 1 })
      .lean<{ displayOrder?: number }>()
      .exec();

    let displayOrder = lastProduct?.displayOrder;

    if (displayOrder === undefined) {
      displayOrder = await productMongooseModel.countDocuments().exec();
    }

    const product = await productMongooseModel.create({
      ...productData.product,
      displayOrder: displayOrder + 1,
    });

    return product.toObject() as IProduct;
  }

  public static async updateProduct(productData: {
    productId: string;
    updateData: Partial<IProductInput>;
    expectedStockVersion?: number;
  }): Promise<IProduct | null> {
    const updateData = productData.updateData;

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

    for (const field of Object.keys(updateData)) {
      if (!allowedFieldArray.includes(field)) {
        throw new Error("Unsupported product update field: " + field);
      }
    }

    const updateContainsStock = Object.prototype.hasOwnProperty.call(
      updateData,
      "stockArray",
    );

    const updateFilter: Record<string, unknown> = {
      productId: productData.productId,
    };

    const updateOperation: Record<string, unknown> = {
      $set: updateData,
    };

    if (updateContainsStock) {
      const expectedStockVersion = productData.expectedStockVersion;

      if (
        expectedStockVersion === undefined ||
        !Number.isInteger(expectedStockVersion) ||
        expectedStockVersion < 0
      ) {
        throw new Error(
          "A valid expected stock version is required when updating stock",
        );
      }

      if (expectedStockVersion === 0) {
        updateFilter.$or = [
          { stockVersion: 0 },
          { stockVersion: { $exists: false } },
        ];
      }

      if (expectedStockVersion > 0) {
        updateFilter.stockVersion = expectedStockVersion;
      }

      updateOperation.$inc = {
        stockVersion: 1,
      };
    }

    const product = await productMongooseModel
      .findOneAndUpdate(updateFilter, updateOperation, {
        returnDocument: "after",
        runValidators: true,
      })
      .lean<IProduct>()
      .exec();

    if (product) {
      return product;
    }

    if (updateContainsStock) {
      const existingProduct = await productMongooseModel
        .findOne({
          productId: productData.productId,
        })
        .select({ productId: 1 })
        .lean()
        .exec();

      if (existingProduct) {
        throw new StockVersionConflictError();
      }
    }

    return null;
  }

  public static async deleteProduct(productQuery: {
    productId: string;
  }): Promise<IProduct | null> {
    const product = await productMongooseModel
      .findOneAndDelete({ productId: productQuery.productId })
      .lean<IProduct>()
      .exec();

    return product;
  }

  public static async decrementStockAtomic(stockReduction: {
    productId: string;
    size: string;
    quantity: number;
  }): Promise<IProduct | null> {
    const updatedProduct = await productMongooseModel
      .findOneAndUpdate(
        {
          productId: stockReduction.productId,
          stockArray: {
            $elemMatch: {
              size: stockReduction.size,
              quantity: { $gte: stockReduction.quantity },
            },
          },
        },
        {
          $inc: {
            "stockArray.$.quantity": -stockReduction.quantity,
            stockVersion: 1,
          },
        },
        { returnDocument: "after" },
      )
      .lean<IProduct>()
      .exec();

    return updatedProduct;
  }

  public static async incrementStockAtomic(stockRestoration: {
    productId: string;
    size: string;
    quantity: number;
    operationId: string;
  }): Promise<IProduct | null> {
    const updatedProduct = await productMongooseModel
      .findOneAndUpdate(
        {
          productId: stockRestoration.productId,
          restoredStockOperationArray: {
            $ne: stockRestoration.operationId,
          },
          stockArray: {
            $elemMatch: {
              size: stockRestoration.size,
            },
          },
        },
        {
          $inc: {
            "stockArray.$.quantity": stockRestoration.quantity,
            stockVersion: 1,
          },
          $addToSet: {
            restoredStockOperationArray: stockRestoration.operationId,
          },
        },
        { returnDocument: "after" },
      )
      .lean<IProduct>()
      .exec();

    if (updatedProduct) {
      return updatedProduct;
    }

    const existingProduct = await productMongooseModel
      .findOne({
        productId: stockRestoration.productId,
      })
      .lean<IProduct>()
      .exec();

    if (
      existingProduct &&
      existingProduct.restoredStockOperationArray &&
      existingProduct.restoredStockOperationArray.includes(
        stockRestoration.operationId,
      )
    ) {
      return existingProduct;
    }

    return null;
  }

  public static async updateRatingAggregate(ratingData: {
    productId: string;
    ratingAverage: number;
    ratingCount: number;
  }): Promise<IProduct | null> {
    const product = await productMongooseModel
      .findOneAndUpdate(
        { productId: ratingData.productId },
        {
          $set: {
            ratingAverage: ratingData.ratingAverage,
            ratingCount: ratingData.ratingCount,
          },
        },
        { returnDocument: "after" },
      )
      .lean<IProduct>()
      .exec();

    return product;
  }
  public static async updateDemoRatingAggregate(ratingData: {
    productId: string;
    demoRatingAverage: number;
    demoRatingCount: number;
  }): Promise<IProduct | null> {
    const product = await productMongooseModel
      .findOneAndUpdate(
        { productId: ratingData.productId },
        {
          $set: {
            demoRatingAverage: ratingData.demoRatingAverage,
            demoRatingCount: ratingData.demoRatingCount,
          },
        },
        { returnDocument: "after" },
      )
      .lean<IProduct>()
      .exec();

    return product;
  }
  public static async getLowStockProductArray(stockQuery: {
    threshold: number;
  }): Promise<IProduct[]> {
    const productArray = await productMongooseModel
      .find({
        "stockArray.quantity": { $lte: stockQuery.threshold },
      })
      .lean<IProduct[]>()
      .exec();

    return productArray;
  }
}
