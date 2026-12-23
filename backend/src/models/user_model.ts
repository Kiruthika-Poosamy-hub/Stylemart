
import mongoose, { Schema } from "mongoose";
import { randomInt } from "node:crypto";
import { OrderModel } from "./order_model.js";

export type IUserRole = "admin" | "user";
export interface IUserProfileAddress {
  street: string;
  city: string;
  pinCode: string;
}

export interface IUserProfileUpdate {
  userName?: string;
  profilePictureUrl?: string;
  deliveryAddress?: IUserProfileAddress;
}
export interface IUser {
  userId: string;
  mobileNumber: string;
  userName: string;
  roleArray: IUserRole[];
  createdAt: Date;
  updatedAt?: Date;
  profilePictureUrl?: string;
  deliveryAddress?: IUserProfileAddress;
}

export interface IUserInput {
  mobileNumber: string;
  userName: string;
  roleArray: IUserRole[];
}

export interface IUserCustomer {
  userId: string;
  mobileNumber: string;
  userName: string;
  createdAt: Date;
}

const userSchema = new Schema<IUser>(
  {
    userId: {
      type: String,
      required: true,
      unique: true,
      match: /^[A-Za-z0-9]{6}$/
    },
    mobileNumber: {
      type: String,
      required: true,
      unique: true,
      trim: true
    },
    userName: {
      type: String,
      required: true,
      trim: true
    },
       roleArray: {
      type: [String],
      required: true,
      enum: ["admin", "user"],
      default: ["user"],
      validate: {
        validator: function (roleArray: IUserRole[]): boolean {
          return (
            Array.isArray(roleArray) &&
            roleArray.length > 0 &&
            roleArray.every(function (roleValue: IUserRole): boolean {
              return roleValue === "admin" || roleValue === "user";
            }) &&
            new Set(roleArray).size === roleArray.length
          );
        },
        message: "Roles must contain unique valid values: admin or user"
      }
    },
    profilePictureUrl: {
      type: String,
      default: ""
    },
    deliveryAddress: {
      street: {
        type: String,
        trim: true
      },
      city: {
        type: String,
        trim: true
      },
      pinCode: {
        type: String,
        trim: true
      }
    }
  },
  {
    timestamps: true,
    collection: "user"
  }
);

const userMongooseModel: mongoose.Model<IUser> =
  (mongoose.models.User as mongoose.Model<IUser>) ||
  mongoose.model<IUser>("User", userSchema);

export class UserModel {
  private static generateUserId(): string {
    const characterArray =
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";

    let userId = "";

    for (let index = 0; index < 6; index += 1) {
      const randomIndex = randomInt(0, characterArray.length);
      userId += characterArray[randomIndex];
    }

    return userId;
  }

  private static isDuplicateUserIdError(error: unknown): boolean {
    if (
      typeof error !== "object" ||
      error === null ||
      !("code" in error) ||
      !("keyPattern" in error)
    ) {
      return false;
    }

    const duplicateError = error as {
      code?: number;
      keyPattern?: Record<string, unknown>;
    };

    return (
      duplicateError.code === 11000 &&
      duplicateError.keyPattern?.userId === 1
    );
  }

  public static async getUserByMobileNumber(userQuery: {
    mobileNumber: string;
  }): Promise<IUser | null> {
    const user = await userMongooseModel
      .findOne({ mobileNumber: userQuery.mobileNumber })
      .lean<IUser>()
      .exec();

    return user;
  }

  public static async getUserById(userQuery: {
    userId: string;
    role?: IUserRole;
  }): Promise<IUser | null> {
    const query: {
      userId: string;
      roleArray?: { $in: IUserRole[] };
    } = {
      userId: userQuery.userId
    };

    if (userQuery.role) {
      query.roleArray = { $in: [userQuery.role] };
    }

    const user = await userMongooseModel
      .findOne(query)
      .lean<IUser>()
      .exec();

    return user;
  }

  public static async getCustomerArray(customerQuery: {
    searchKeyword?: string;
  }): Promise<IUserCustomer[]> {
    const searchKeyword = customerQuery.searchKeyword
      ? customerQuery.searchKeyword.trim()
      : "";

    const customerArray = await userMongooseModel
      .find({
        roleArray: { $in: ["user"] }
      })
      .select({
        _id: 0,
        userId: 1,
        userName: 1,
        mobileNumber: 1,
        createdAt: 1
      })
      .sort({ createdAt: -1 })
      .lean<IUserCustomer[]>()
      .exec();

    const userIdArray = customerArray.map(function (
      customer: IUserCustomer
    ): string {
      return customer.userId;
    });

    const latestCustomerNameArray =
      await OrderModel.getLatestCustomerNameArray({
        userIdArray: userIdArray
      });

    const customerNameMap = new Map<string, string>();

    latestCustomerNameArray.forEach(function (customerName: {
      userId: string;
      customerName: string;
    }): void {
      customerNameMap.set(
        customerName.userId,
        customerName.customerName
      );
    });

    const resolvedCustomerArray = customerArray.map(function (
      customer: IUserCustomer
    ): IUserCustomer {
      const userName = customer.userName
        ? customer.userName.trim()
        : "";

      const latestOrderName =
        customerNameMap.get(customer.userId) || "";

      return {
        ...customer,
        userName: userName || latestOrderName || "Name not available"
      };
    });

    if (!searchKeyword) {
      return resolvedCustomerArray;
    }

    const escapedKeyword = searchKeyword.replace(
      /[.*+?^${}()|[\]\\]/g,
      "\\$&"
    );

    const searchExpression = new RegExp(escapedKeyword, "i");

    const filteredCustomerArray = resolvedCustomerArray.filter(
      function (customer: IUserCustomer): boolean {
        return (
          searchExpression.test(customer.userName) ||
          searchExpression.test(customer.mobileNumber)
        );
      }
    );

    return filteredCustomerArray;
  }

  public static async createUser(userData: {
    user: IUserInput;
  }): Promise<IUser> {
    let attempt = 0;

    while (attempt < 10) {
      attempt += 1;

      const userId = UserModel.generateUserId();

      try {
        const user = await userMongooseModel.create({
          ...userData.user,
          userId: userId
        });

        return user.toObject() as IUser;
      } catch (error: unknown) {
        if (!UserModel.isDuplicateUserIdError(error)) {
          throw error;
        }
      }
    }

    throw new Error("Unable to generate a unique user ID. Try again.");
  }
    public static async updateUserProfile(profileUpdate: {
    userId: string;
    updateData: IUserProfileUpdate;
  }): Promise<IUser | null> {
    const updatedUser = await userMongooseModel
      .findOneAndUpdate(
        {
          userId: profileUpdate.userId
        },
        {
          $set: profileUpdate.updateData
        },
        {
          returnDocument: "after",
          runValidators: true
        }
      )
      .lean<IUser>()
      .exec();

    return updatedUser;
  }
  public static async getUserCount(userQuery: {
    roleArray: IUserRole;
  }): Promise<number> {
    const count = await userMongooseModel
      .countDocuments({
        roleArray: { $in: [userQuery.roleArray] }
      })
      .exec();

    return count;
  }
}
