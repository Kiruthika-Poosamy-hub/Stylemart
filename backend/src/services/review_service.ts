import {
  ReviewModel,
  type IReview,
  type IReviewInput,
} from "../models/review_model.js";
import { ProductModel } from "../models/product_model.js";

export class ReviewService {
  public static async createReview(reviewData: {
    review: IReviewInput;
  }): Promise<IReview> {
    const input = reviewData.review;

    const productId = input.productId ? input.productId.trim() : "";
    const userId = input.userId ? input.userId.trim() : "";
    const userName = input.userName ? input.userName.trim() : "";
    const comment = input.comment ? input.comment.trim() : "";

    if (!productId || !userId || !userName) {
      throw new Error("Product ID, User ID, and User Name are required");
    }

    if (
      !Number.isInteger(input.rating) ||
      input.rating < 1 ||
      input.rating > 5
    ) {
      throw new Error("Rating must be an integer between 1 and 5");
    }

    if (!comment) {
      throw new Error("Review comment cannot be empty");
    }

    const product = await ProductModel.getProductById({
      productId: productId,
    });

    if (!product) {
      throw new Error("Product not found");
    }

    const existingReview = await ReviewModel.getReviewByUserAndProduct({
      userId: userId,
      productId: productId,
    });

    if (existingReview) {
      throw new Error("You have already reviewed this product");
    }

    let createdReview: IReview;

    try {
      createdReview = await ReviewModel.createReview({
        review: {
          productId: productId,
          userId: userId,
          userName: userName,
          rating: input.rating,
          comment: comment,
        },
      });
    } catch (error: unknown) {
      if (
        error &&
        typeof error === "object" &&
        "code" in error &&
        error.code === 11000
      ) {
        throw new Error("You have already reviewed this product");
      }

      throw error;
    }

    const genuineReviewArray =
      await ReviewModel.getGenuineReviewArrayByProductId({
        productId: productId,
      });

    let ratingSum = 0;

    for (const review of genuineReviewArray) {
      ratingSum += review.rating;
    }

    const averageRating =
      genuineReviewArray.length > 0 ? ratingSum / genuineReviewArray.length : 0;

    const roundedRating = Math.round(averageRating * 10) / 10;

    await ProductModel.updateRatingAggregate({
      productId: productId,
      ratingAverage: roundedRating,
      ratingCount: genuineReviewArray.length,
    });

    return createdReview;
  }

  public static async getReviewArrayByProductId(productQuery: {
    productId: string;
  }): Promise<IReview[]> {
    const trimmedId = productQuery.productId
      ? productQuery.productId.trim()
      : "";

    if (!trimmedId) {
      throw new Error("Product ID is required");
    }

    const reviewArray = await ReviewModel.getReviewArrayByProductId({
      productId: trimmedId,
    });

    return reviewArray;
  }
}
