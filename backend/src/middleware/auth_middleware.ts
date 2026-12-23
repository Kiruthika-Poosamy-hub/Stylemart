
import type { Request, Response, NextFunction } from "express";
import jwt from "jsonwebtoken";
import { UserModel, IUserRole } from "../models/user_model.js";

export interface IAuthTokenPayload {
  userId: string;
  userName: string;
  mobileNumber: string;
  roleArray: IUserRole[];
  isAdmin: boolean;
  iat?: number;
  exp?: number;
}

export class AuthMiddleware {
  public static async ioRequireAuthenticated(
    ioReq: Request,
    ioRes: Response,
    ioNext: NextFunction
  ): Promise<void> {
    const authorizationHeader = ioReq.headers.authorization;

    if (!authorizationHeader || !authorizationHeader.startsWith("Bearer ")) {
      ioRes.status(401).json({
        success: false,
        message: "Authentication token is required"
      });
      return;
    }

    const token = authorizationHeader.slice(7);
    const jwtSecret = process.env.JWT_SECRET;

    if (!jwtSecret || jwtSecret.length < 32) {
      ioRes.status(500).json({
        success: false,
        message: "Authentication is not configured"
      });
      return;
    }

    let decoded: string | jwt.JwtPayload;

    try {
      decoded = jwt.verify(token, jwtSecret, {
        algorithms: ["HS256"]
      });
    } catch (error: unknown) {
      ioRes.status(401).json({
        success: false,
        message: "Invalid or expired authentication token"
      });
      return;
    }

    if (
      typeof decoded === "string" ||
      typeof decoded.userId !== "string" ||
      typeof decoded.mobileNumber !== "string" ||
      !Array.isArray(decoded.roleArray) ||
      decoded.roleArray.length === 0 ||
      !decoded.roleArray.every(function (roleValue: unknown): boolean {
        return roleValue === "admin" || roleValue === "user";
      }) ||
      new Set(decoded.roleArray).size !== decoded.roleArray.length
    ) {
      ioRes.status(401).json({
        success: false,
        message: "Invalid authentication token"
      });
      return;
    }

    const tokenRoleArray: IUserRole[] = decoded.roleArray;

    try {
      const currentUser = await UserModel.getUserById({
        userId: decoded.userId
      });

      if (!currentUser) {
        ioRes.status(401).json({
          success: false,
          message: "User account no longer exists. Please log in again"
        });
        return;
      }

      const roleArrayMatches =
        tokenRoleArray.length === currentUser.roleArray.length &&
        tokenRoleArray.every(function (roleValue: IUserRole): boolean {
          return currentUser.roleArray.includes(roleValue);
        });

      if (
        currentUser.mobileNumber !== decoded.mobileNumber ||
        !roleArrayMatches
      ) {
        ioRes.status(401).json({
          success: false,
          message: "User account has changed. Please log in again"
        });
        return;
      }

      const authUser: IAuthTokenPayload = {
        userId: currentUser.userId,
        userName: currentUser.userName,
        mobileNumber: currentUser.mobileNumber,
        roleArray: currentUser.roleArray,
        isAdmin: currentUser.roleArray.includes("admin"),
        iat: decoded.iat,
        exp: decoded.exp
      };

      ioRes.locals.authUser = authUser;
      ioNext();
    } catch (error: unknown) {
      console.error("Authentication user verification failed:", error);

      ioRes.status(500).json({
        success: false,
        message: "Unable to verify user authentication"
      });
    }
  }

  public static async ioRequireAdmin(
    ioReq: Request,
    ioRes: Response,
    ioNext: NextFunction
  ): Promise<void> {
    const authUser = ioRes.locals.authUser as IAuthTokenPayload | undefined;

    if (!authUser) {
      ioRes.status(401).json({
        success: false,
        message: "Authentication is required"
      });
      return;
    }

    if (
      !authUser.roleArray.includes("admin") ||
      authUser.isAdmin !== true
    ) {
      ioRes.status(403).json({
        success: false,
        message: "Administrator access is required"
      });
      return;
    }

    try {
      const admin = await UserModel.getUserByMobileNumber({
        mobileNumber: authUser.mobileNumber
      });

      if (
        !admin ||
        !admin.roleArray.includes("admin") ||
        admin.userId !== authUser.userId
      ) {
        ioRes.status(403).json({
          success: false,
          message: "Administrator access is required"
        });
        return;
      }

      ioNext();
    } catch (error: unknown) {
      console.error("Admin authorization failed:", error);

      ioRes.status(500).json({
        success: false,
        message: "Unable to verify administrator access"
      });
    }
  }
}
