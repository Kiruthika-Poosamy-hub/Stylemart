
import jwt from "jsonwebtoken";

import {
  UserModel,
  IUserRole
} from "../models/user_model.js";

export interface ISocketUserSession {
  userId: string;
  userName: string;
  mobileNumber: string;
  roleArray: IUserRole[];
  isAdmin: boolean;
}

export class SocketAuthService {
  public static async authenticateSocket(data: {
    token: string;
  }): Promise<ISocketUserSession> {
    const token = data.token.trim();
    const jwtSecret = process.env.JWT_SECRET;

    if (!token) {
      throw new Error("Authentication token is required");
    }

    if (!jwtSecret || jwtSecret.length < 32) {
      throw new Error("Authentication is not configured");
    }

    let decoded: string | jwt.JwtPayload;

    try {
      decoded = jwt.verify(token, jwtSecret, {
        algorithms: ["HS256"]
      });
    } catch (error: unknown) {
      throw new Error("Invalid or expired authentication token");
    }

    if (
      typeof decoded === "string" ||
      typeof decoded.userId !== "string" ||
      typeof decoded.mobileNumber !== "string" ||
      !Array.isArray(decoded.roleArray) ||
      decoded.roleArray.length === 0 ||
      !decoded.roleArray.every(function (
        roleValue: unknown
      ): boolean {
        return roleValue === "admin" || roleValue === "user";
      }) ||
      new Set(decoded.roleArray).size !== decoded.roleArray.length
    ) {
      throw new Error("Invalid authentication token");
    }

    const tokenRoleArray = decoded.roleArray as IUserRole[];

    const currentUser = await UserModel.getUserById({
      userId: decoded.userId
    });

    if (!currentUser) {
      throw new Error("User account no longer exists. Please log in again");
    }

    const roleArrayMatches =
      tokenRoleArray.length === currentUser.roleArray.length &&
      tokenRoleArray.every(function (
        roleValue: IUserRole
      ): boolean {
        return currentUser.roleArray.includes(roleValue);
      });

    if (
      currentUser.mobileNumber !== decoded.mobileNumber ||
      !roleArrayMatches
    ) {
      throw new Error("User account has changed. Please log in again");
    }

    return {
      userId: currentUser.userId,
      userName: currentUser.userName,
      mobileNumber: currentUser.mobileNumber,
      roleArray: currentUser.roleArray,
      isAdmin: currentUser.roleArray.includes("admin")
    };
  }
}
