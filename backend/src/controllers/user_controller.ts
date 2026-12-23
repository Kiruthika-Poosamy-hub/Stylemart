import type { Request, Response } from "express";
import {
  UserService
} from "../services/user_service.js";
import type {
  IUserProfileUpdate
} from "../models/user_model.js";

export class UserController {
  public static async ioGetUserProfile(
    req: Request,
    res: Response
  ): Promise<void> {
    try {
      const userId = res.locals.authUser.userId;

      const user = await UserService.getUserProfile({
        userId: userId
      });

      if (!user) {
        res.status(404).json({
          success: false,
          message: "User profile not found"
        });
        return;
      }

      res.status(200).json({
        success: true,
        data: {
          userId: user.userId,
          userName: user.userName,
          mobileNumber: user.mobileNumber,
          roleArray: user.roleArray,
          profilePictureUrl: user.profilePictureUrl || "",
          deliveryAddress: user.deliveryAddress || null
        }
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to retrieve user profile";

      res.status(500).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioUpdateUserProfile(
    req: Request,
    res: Response
  ): Promise<void> {
    try {
      const userId = res.locals.authUser.userId;
      const profileData = req.body.profileUpdate || req.body;
      const updateData: IUserProfileUpdate = {};

      if (profileData.userName !== undefined) {
        if (typeof profileData.userName !== "string") {
          res.status(400).json({
            success: false,
            message: "Name must be text"
          });
          return;
        }

        updateData.userName = profileData.userName;
      }

      if (profileData.deliveryAddress !== undefined) {
        const address = profileData.deliveryAddress;

        if (
          typeof address !== "object" ||
          address === null ||
          typeof address.street !== "string" ||
          typeof address.city !== "string" ||
          typeof address.pinCode !== "string"
        ) {
          res.status(400).json({
            success: false,
            message: "Invalid delivery address"
          });
          return;
        }

        updateData.deliveryAddress = {
          street: address.street,
          city: address.city,
          pinCode: address.pinCode
        };
      }

      const user = await UserService.updateUserProfile({
        userId: userId,
        updateData: updateData
      });

      if (!user) {
        res.status(404).json({
          success: false,
          message: "User profile not found"
        });
        return;
      }

      res.status(200).json({
        success: true,
        message: "Profile updated successfully",
        data: {
          userId: user.userId,
          userName: user.userName,
          mobileNumber: user.mobileNumber,
          roleArray: user.roleArray,
          profilePictureUrl: user.profilePictureUrl || "",
          deliveryAddress: user.deliveryAddress || null
        }
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to update user profile";

      const validationMessageArray = [
        "User ID is required",
        "Name is required",
        "Name cannot exceed 50 characters",
        "All delivery address fields are required",
        "Street cannot exceed 200 characters",
        "City cannot exceed 100 characters",
        "PIN code must contain exactly 6 digits",
        "At least one profile field is required"
      ];

      const statusCode = validationMessageArray.includes(message)
        ? 400
        : 500;

      res.status(statusCode).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioUploadProfilePicture(
    req: Request,
    res: Response
  ): Promise<void> {
    try {
      if (!req.file) {
        res.status(400).json({
          success: false,
          message: "No profile picture provided"
        });
        return;
      }

      const userId = res.locals.authUser.userId;

      const uploadResult = await UserService.uploadProfilePicture({
        userId: userId,
        temporaryFilePath: req.file.path
      });

      res.status(200).json({
        success: true,
        message: "Profile picture uploaded successfully",
        data: {
          pictureUrl: uploadResult.pictureUrl
        }
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to upload profile picture";

      const validationMessageArray = [
        "User ID is required",
        "Invalid user ID",
        "No profile picture provided",
        "User profile not found",
        "Unsupported image format"
      ];

      if (validationMessageArray.includes(message)) {
        res.status(400).json({
          success: false,
          message: message
        });
        return;
      }

      console.error("Profile picture upload failed:", error);

      res.status(500).json({
        success: false,
        message: "Failed to upload profile picture"
      });
    }
  }
}
