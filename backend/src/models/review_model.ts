import mongoose, { Schema } from "mongoose";
import { randomUUID } from "node:crypto";

export interface IReview {
  reviewId: string;
  productId: string;
  userId: string;
  userName: string;
  rating: number;
  comment: string;
  isDemo?: boolean;
  createdAt: Date;
}

export interface IReviewInput {
  reviewId?: string;
  productId: string;
  userId: string;
  userName: string;
  rating: number;
  comment: string;
  isDemo?: boolean;
}

const reviewSchema = new Schema<IReview>(
  {
    reviewId: {
      type: String,
      required: true,
      unique: true,
      default: function (): string {
        return randomUUID().toString();
      },
    },
    productId: {
      type: String,
      required: true,
      trim: true,
    },
    userId: {
      type: String,
      required: true,
      trim: true,
    },
    userName: {
      type: String,
      required: true,
      trim: true,
    },
    rating: {
      type: Number,
      required: true,
      min: 1,
      max: 5,
    },
    comment: {
      type: String,
      required: true,
      trim: true,
    },
    isDemo: {
      type: Boolean,
      default: false,
    },
  },
  {
    timestamps: true,
    collection: "review",
  },
);

reviewSchema.index(
  {
    userId: 1,
    productId: 1,
  },
  {
    unique: true,
    name: "unique_user_product_review",
  },
);

reviewSchema.index(
  {
    productId: 1,
    createdAt: -1,
  },
  {
    name: "product_created_at_review",
  },
);

const reviewMongooseModel: mongoose.Model<IReview> =
  (mongoose.models.Review as mongoose.Model<IReview>) ||
  mongoose.model<IReview>("Review", reviewSchema);

export class ReviewModel {
  public static async createReview(reviewData: {
    review: IReviewInput;
  }): Promise<IReview> {
    const review = await reviewMongooseModel.create(reviewData.review);

    return review.toObject() as IReview;
  }

  public static async getReviewArrayByProductId(productQuery: {
    productId: string;
  }): Promise<IReview[]> {
    const reviewArray = await reviewMongooseModel
      .find({ productId: productQuery.productId })
      .sort({ createdAt: -1 })
      .lean<IReview[]>()
      .exec();

    return reviewArray;
  }
  public static async getGenuineReviewArrayByProductId(query: {
    productId: string;
  }): Promise<IReview[]> {
    const reviewArray = await reviewMongooseModel
      .find({
        productId: query.productId,
        isDemo: { $ne: true },
      })
      .sort({ createdAt: -1 })
      .lean<IReview[]>()
      .exec();

    return reviewArray;
  }

  public static async getReviewByUserAndProduct(query: {
    userId: string;
    productId: string;
  }): Promise<IReview | null> {
    const review = await reviewMongooseModel
      .findOne({
        userId: query.userId,
        productId: query.productId,
      })
      .lean<IReview>()
      .exec();

    return review;
  }
}
