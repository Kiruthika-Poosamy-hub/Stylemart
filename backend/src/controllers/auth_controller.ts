
import type { Request, Response } from "express";
import { AuthService } from "../services/auth_service.js";

export class AuthController {
  private static ioGetErrorStatus(error: unknown): number {
    const message = error instanceof Error ? error.message : "";

    if (
      message === "A valid 10-digit mobile number is required" ||
      message === "Account not found. Please register." ||
      message === "Account already registered. Please login." ||
      message === "Administrator mobile number cannot be registered as a customer" ||
      message === "Please enter a valid 6-digit OTP" ||
      message === "No active OTP found. Please request a new OTP" ||
      message === "OTP has expired. Please request a new one" ||
      message === "Maximum wrong attempts (3) reached. Please request a new OTP" ||
      message === "Incorrect OTP. 3 wrong attempts reached. Please request a new OTP" ||
      message.startsWith("Incorrect OTP.") ||
      message.startsWith("Please wait ")
    ) {
      return 400;
    }

    return 500;
  }

  public static async ioGenerateOtp(req: Request, res: Response): Promise<void> {
    try {
      const otpRequest = req.body.otpRequest || req.body;
      const result = await AuthService.generateOtp({
        otpRequest: otpRequest
      });

      res.status(200).json({
        success: true,
        data: result
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to generate OTP";

      const status = AuthController.ioGetErrorStatus(error);

      res.status(status).json({
        success: false,
        message: message
      });
    }
  }

  public static async ioVerifyOtp(req: Request, res: Response): Promise<void> {
    try {
      const otpVerification = req.body.otpVerification || req.body;
      const result = await AuthService.verifyOtp({
        otpVerification: otpVerification
      });

      res.status(200).json({
        success: true,
        data: result
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to verify OTP";

      const status = AuthController.ioGetErrorStatus(error);

      res.status(status).json({
        success: false,
        message: message
      });
    }
  }


  public static async ioGetSmsOutbox(req: Request, res: Response): Promise<void> {
    if (process.env.NODE_ENV !== "development") {
      res.status(404).json({
        success: false,
        message: "SMS inbox is available only in development mode"
      });
      return;
    }

    try {
      const smsQuery = req.body.smsQuery || req.body || {};
      const smsArray = await AuthService.getSmsOutboxArray({
        smsQuery: smsQuery
      });

      res.status(200).json({
        success: true,
        data: smsArray
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to fetch SMS outbox";

      res.status(500).json({
        success: false,
        message: message
      });
    }
  }

}
