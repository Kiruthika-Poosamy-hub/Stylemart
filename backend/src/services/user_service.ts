import fs from "node:fs";
import { randomUUID } from "node:crypto";
import path from "node:path";
import sharp from "sharp";

import {
  UserModel,
  type IUser,
  type IUserProfileUpdate
} from "../models/user_model.js";

export class UserService {
  public static async getUserProfile(userQuery: {
    userId: string;
  }): Promise<IUser | null> {
    const userId = userQuery.userId.trim();

    if (!userId) {
      throw new Error("User ID is required");
    }

    const user = await UserModel.getUserById({
      userId: userId
    });

    return user;
  }

  public static async updateUserProfile(profileUpdate: {
    userId: string;
    updateData: IUserProfileUpdate;
  }): Promise<IUser | null> {
    const userId = profileUpdate.userId.trim();
    const updateData = profileUpdate.updateData;
    const validatedUpdateData: IUserProfileUpdate = {};

    if (!userId) {
      throw new Error("User ID is required");
    }

    if (updateData.userName !== undefined) {
      const userName = updateData.userName.trim();

      if (!userName) {
        throw new Error("Name is required");
      }

      if (userName.length > 50) {
        throw new Error("Name cannot exceed 50 characters");
      }

      validatedUpdateData.userName = userName;
    }

    if (updateData.deliveryAddress !== undefined) {
      const street = updateData.deliveryAddress.street.trim();
      const city = updateData.deliveryAddress.city.trim();
      const pinCode = updateData.deliveryAddress.pinCode.trim();

      if (!street || !city || !pinCode) {
        throw new Error("All delivery address fields are required");
      }

      if (street.length > 200) {
        throw new Error("Street cannot exceed 200 characters");
      }

      if (city.length > 100) {
        throw new Error("City cannot exceed 100 characters");
      }

      if (!/^[0-9]{6}$/.test(pinCode)) {
        throw new Error("PIN code must contain exactly 6 digits");
      }

      validatedUpdateData.deliveryAddress = {
        street: street,
        city: city,
        pinCode: pinCode
      };
    }

    if (updateData.profilePictureUrl !== undefined) {
      const profilePictureUrl = updateData.profilePictureUrl.trim();

      if (!profilePictureUrl.startsWith("/uploads/profiles/")) {
        throw new Error("Invalid profile picture URL");
      }

      validatedUpdateData.profilePictureUrl = profilePictureUrl;
    }

    if (Object.keys(validatedUpdateData).length === 0) {
      throw new Error("At least one profile field is required");
    }

    const updatedUser = await UserModel.updateUserProfile({
      userId: userId,
      updateData: validatedUpdateData
    });

    return updatedUser;
  }

  public static async uploadProfilePicture(uploadData: {
    userId: string;
    temporaryFilePath: string;
  }): Promise<{ pictureUrl: string }> {
    const temporaryFilePath = uploadData.temporaryFilePath;

    try {
      const userId = uploadData.userId.trim();

      if (!userId) {
        throw new Error("User ID is required");
      }

      if (!/^[a-zA-Z0-9]{6}$/.test(userId)) {
        throw new Error("Invalid user ID");
      }

      if (!temporaryFilePath) {
        throw new Error("No profile picture provided");
      }

      const user = await UserModel.getUserById({
        userId: userId
      });

      if (!user) {
        throw new Error("User profile not found");
      }

      const profileDirPath = path.join(
        process.cwd(),
        "uploads",
        "profiles",
        userId
      );

      await fs.promises.mkdir(profileDirPath, {
        recursive: true
      });

      const fileName = "profile_" + randomUUID() + ".png";

      const filePath = path.join(profileDirPath, fileName);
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
        .resize(400, 400, {
          fit: "cover",
          position: "centre"
        })
        .png()
        .toFile(filePath);

      const pictureUrl = "/uploads/profiles/" +
        userId + "/" + fileName;

            try {
const updatedUser = await UserModel.updateUserProfile({
          userId: userId,
          updateData: {
            profilePictureUrl: pictureUrl
          }
        });

        if (!updatedUser) {
          throw new Error("Failed to save profile picture");
        }
      } catch (error: unknown) {
        await fs.promises.unlink(filePath).catch(function (): void {});
        throw error;
      }
      return {
        pictureUrl: pictureUrl
      };
    } finally {
      if (temporaryFilePath && fs.existsSync(temporaryFilePath)) {
        await fs.promises.unlink(temporaryFilePath).catch(function (): void {});
      }
    }
  }
}
