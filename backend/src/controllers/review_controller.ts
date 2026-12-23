import type { Request, Response } from "express";
import { ReviewService } from "../services/review_service.js";
import type { IAuthTokenPayload } from "../middleware/auth_middleware.js";

export class ReviewController {
  public static async ioCreateReview(req: Request, res: Response): Promise<void> {
    const authUser = res.locals.authUser as IAuthTokenPayload | undefined;

    if (!authUser) {
      res.status(401).json({
        success: false,
        message: "Authentication is required"
      });
      return;
    }

    try {
      const reviewInput = req.body.review || req.body;

      const review = await ReviewService.createReview({
        review: {
          ...reviewInput,
          userId: authUser.userId,
          userName: authUser.userName
        }
      });

      res.status(201).json({
        success: true,
        message: "Review submitted successfully",
        data: review
      });
    } catch (error: unknown) {
      const expectedErrorMessageArray = [
        "Product ID, User ID, and User Name are required",
        "Rating must be an integer between 1 and 5",
        "Review comment cannot be empty",
        "Product not found",
        "You have already reviewed this product"
      ];

      let statusCode = 500;
      let message = "Failed to submit review";

      if (
        error instanceof Error &&
        expectedErrorMessageArray.includes(error.message)
      ) {
        statusCode = 400;
        message = error.message;
      }

      res.status(statusCode).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioGetProductReviewArray(req: Request, res: Response): Promise<void> {
    try {
      const productId = req.body.productId ||
        req.body.productQuery?.productId ||
        req.query.productId ||
        req.params.productId;

      if (!productId) {
        res.status(400).json({
          success: false,
          message: "Product ID is required"
        });
        return;
      }

      const reviewArray = await ReviewService.getReviewArrayByProductId({
        productId: String(productId)
      });

      res.status(200).json({
        success: true,
        data: reviewArray
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to retrieve reviews";

      res.status(500).json({
        success: false,
        message: message
      });
    }
  }
}
