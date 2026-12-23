
import {
  createHmac,
  randomInt,
  timingSafeEqual
} from "node:crypto";
import jwt from "jsonwebtoken";
import { UserModel } from "../models/user_model.js";
import { OtpModel } from "../models/otp_model.js";
import { SmsOutboxModel } from "../models/sms_outbox_model.js";

export interface IOtpRequest {
  mobileNumber: string;
  mode: "login" | "register";
}

export interface IOtpVerification {
  mobileNumber: string;
  otpCode: string;
  userName?: string;
  mode?: "login" | "register";
}

export interface IUserSession {
  userId: string;
  userName: string;
  mobileNumber: string;
  roleArray: ("admin" | "user")[];
  isAdmin: boolean;
}

export interface ISmsQuery {
  mobileNumber?: string;
  limit?: number;
}

export interface IAuthResult {
  user: IUserSession;
  token: string;
  message: string;
}

export class AuthService {
  private static ioGetOtpHash(data: {
    mobileNumber: string;
    otpCode: string;
  }): string {
    const jwtSecret = process.env.JWT_SECRET;

    if (!jwtSecret || jwtSecret.length < 32) {
      throw new Error("JWT_SECRET must contain at least 32 characters");
    }

    return createHmac("sha256", jwtSecret)
      .update(data.mobileNumber + ":" + data.otpCode)
      .digest("hex");
  }

  private static ioCompareOtpHash(data: {
    storedHash: string;
    submittedHash: string;
  }): boolean {
    if (!/^[a-f0-9]{64}$/i.test(data.storedHash)) {
      return false;
    }

    if (!/^[a-f0-9]{64}$/i.test(data.submittedHash)) {
      return false;
    }

    const storedBuffer = Buffer.from(data.storedHash, "hex");
    const submittedBuffer = Buffer.from(data.submittedHash, "hex");

    return timingSafeEqual(storedBuffer, submittedBuffer);
  }

  private static ioCreateAuthResult(data: {
    user: IUserSession;
    message: string;
  }): IAuthResult {
    const jwtSecret = process.env.JWT_SECRET;

    if (!jwtSecret || jwtSecret.length < 32) {
      throw new Error("JWT_SECRET must contain at least 32 characters");
    }

  const token = jwt.sign(
    {
      userId: data.user.userId,
      userName: data.user.userName,
      mobileNumber: data.user.mobileNumber,
      roleArray: data.user.roleArray,
      isAdmin: data.user.isAdmin
    },
    jwtSecret,
    {
      algorithm: "HS256",
      expiresIn: "30d"
    }
  );

    return {
      user: data.user,
      token: token,
      message: data.message
    };
  }

  public static async generateOtp(requestData: {
    otpRequest: IOtpRequest;
  }): Promise<{
    success: boolean;
    message: string;
    resendCooldownSeconds: number;
    developmentOtp?: string;
  }> {
    const rawNumber = requestData.otpRequest.mobileNumber
      ? requestData.otpRequest.mobileNumber.trim()
      : "";

    if (!/^[0-9]{10}$/.test(rawNumber)) {
      throw new Error("A valid 10-digit mobile number is required");
    }

    const mode = requestData.otpRequest.mode;

    if (mode !== "login" && mode !== "register") {
      throw new Error("Invalid authentication mode");
    }

    const existingUser = await UserModel.getUserByMobileNumber({
      mobileNumber: rawNumber
    });

    if (mode === "login" && !existingUser) {
      throw new Error("Account not found. Please register.");
    }

    if (
      mode === "register" &&
      existingUser &&
      existingUser.roleArray.includes("admin")
    ) {
      throw new Error(
        "Administrator mobile number cannot be registered as a customer"
      );
    }

    if (mode === "register" && existingUser) {
      throw new Error("Account already registered. Please login.");
    }

    const cooldownClaim = await OtpModel.claimResendCooldown({
      mobileNumber: rawNumber
    });

    try {
      const generatedCode = randomInt(100000, 1000000).toString();
      const otpHash = AuthService.ioGetOtpHash({
        mobileNumber: rawNumber,
        otpCode: generatedCode
      });
      const expiryDate = new Date(Date.now() + 5 * 60 * 1000);

      await OtpModel.saveOtp({
        otp: {
          mobileNumber: rawNumber,
          otpHash: otpHash,
          expiryTime: expiryDate,
          attemptCount: 0,
          lastSentAt: new Date()
        }
      });

      await SmsOutboxModel.createSms({
        sms: {
          mobileNumber: rawNumber,
          otpCode: generatedCode,
          message:
            "Your Shopping Mart verification code is " +
            generatedCode +
            ". It is valid for 5 minutes."
        }
      });

      const responseData: {
        success: boolean;
        message: string;
        resendCooldownSeconds: number;
        developmentOtp?: string;
      } = {
        success: true,
        message: "OTP sent successfully to " + rawNumber,
        resendCooldownSeconds: 30
      };

      if (process.env.NODE_ENV === "development") {
        responseData.developmentOtp = generatedCode;
      }

      return responseData;
    } catch (error: unknown) {
      await OtpModel.releaseResendCooldown({
        mobileNumber: rawNumber,
        claimId: cooldownClaim.claimId
      });

      throw error;
    }
  }

  public static async verifyOtp(verifyData: {
    otpVerification: IOtpVerification;
  }): Promise<IAuthResult> {
    const rawNumber = verifyData.otpVerification.mobileNumber
      ? verifyData.otpVerification.mobileNumber.trim()
      : "";

    const rawCode = verifyData.otpVerification.otpCode
      ? verifyData.otpVerification.otpCode.trim()
      : "";

    const rawUserName = verifyData.otpVerification.userName
      ? verifyData.otpVerification.userName.trim()
      : "";

    const mode = verifyData.otpVerification.mode || "login";

    if (!/^[0-9]{10}$/.test(rawNumber)) {
      throw new Error("A valid 10-digit mobile number is required");
    }

    if (!/^[0-9]{6}$/.test(rawCode)) {
      throw new Error("Please enter a valid 6-digit OTP");
    }

    if (mode !== "login" && mode !== "register") {
      throw new Error("Invalid authentication mode");
    }

    if (mode === "register") {
      if (rawUserName.length < 2 || rawUserName.length > 100) {
        throw new Error("Please enter a valid user name");
      }

      if (!/^[\p{L}\p{M} .'-]+$/u.test(rawUserName)) {
        throw new Error("User name contains invalid characters");
      }
    }

    const existingUser = await UserModel.getUserByMobileNumber({
      mobileNumber: rawNumber
    });

    if (
      existingUser &&
      existingUser.roleArray.includes("admin") &&
      mode === "register"
    ) {
      throw new Error(
        "Administrator mobile number cannot be registered as a customer"
      );
    }

    if (mode === "register" && existingUser) {
      throw new Error("A user already exists. Please log in instead");
    }

    if (mode === "login" && !existingUser) {
      throw new Error("No user found. Please register first");
    }

    const existingOtp = await OtpModel.getOtpByMobileNumber({
      mobileNumber: rawNumber
    });

    if (!existingOtp) {
      throw new Error("No active OTP found. Please request a new OTP");
    }

    const currentTime = Date.now();
    const expiryTime = new Date(existingOtp.expiryTime).getTime();

    if (currentTime >= expiryTime) {
      throw new Error("OTP has expired. Please request a new one");
    }

    if (existingOtp.attemptCount >= 3) {
      throw new Error(
        "Maximum wrong attempts (3) reached. Please request a new OTP"
      );
    }

    const submittedHash = AuthService.ioGetOtpHash({
      mobileNumber: rawNumber,
      otpCode: rawCode
    });

    const isOtpValid = AuthService.ioCompareOtpHash({
      storedHash: existingOtp.otpHash,
      submittedHash: submittedHash
    });

    if (!isOtpValid) {
      const updatedOtp = await OtpModel.incrementAttemptCount({
        mobileNumber: rawNumber,
        otpHash: existingOtp.otpHash
      });

      if (!updatedOtp) {
        throw new Error(
          "OTP is no longer valid. Please request a new OTP"
        );
      }

      const remainingAttempts = 3 - updatedOtp.attemptCount;

      if (remainingAttempts <= 0) {
        throw new Error(
          "Incorrect OTP. 3 wrong attempts reached. Please request a new OTP"
        );
      }

      throw new Error(
        "Incorrect OTP. " + remainingAttempts + " attempts remaining"
      );
    }

    const isOtpConsumed = await OtpModel.consumeOtp({
      mobileNumber: rawNumber,
      otpHash: existingOtp.otpHash
    });

    if (!isOtpConsumed) {
      throw new Error(
        "OTP is invalid, expired, or already used. Please request a new OTP"
      );
    }

    if (existingUser && existingUser.roleArray.includes("admin")) {
      if (!existingUser.userId) {
        throw new Error("Administrator user ID is missing");
      }

      return AuthService.ioCreateAuthResult({
        user: {
          userId: existingUser.userId,
          userName: existingUser.userName,
          mobileNumber: existingUser.mobileNumber,
          roleArray: existingUser.roleArray,
          isAdmin: true
        },
        message: "Admin login successful"
      });
    }

    if (mode === "register") {
      const newUser = await UserModel.createUser({
        user: {
          mobileNumber: rawNumber,
          userName: rawUserName,
          roleArray: ["user"]
        }
      });

      if (!newUser.userId) {
        throw new Error("User ID was not created");
      }

      return AuthService.ioCreateAuthResult({
        user: {
          userId: newUser.userId,
          userName: newUser.userName,
          mobileNumber: newUser.mobileNumber,
          roleArray: newUser.roleArray,
          isAdmin: false
        },
        message: "User created and logged in successfully"
      });
    }

    if (existingUser && existingUser.roleArray.includes("user")) {
      if (!existingUser.userId) {
        throw new Error("User ID is missing");
      }

      return AuthService.ioCreateAuthResult({
        user: {
          userId: existingUser.userId,
          userName: existingUser.userName,
          mobileNumber: existingUser.mobileNumber,
          roleArray: existingUser.roleArray,
          isAdmin: false
        },
        message: "User login successful"
      });
    }

    throw new Error("No user found. Please register first");
  }

  public static async getSmsOutboxArray(queryData: {
    smsQuery?: ISmsQuery;
  }): Promise<{
    smsId: string;
    mobileNumber: string;
    message: string;
    otpCode: string;
    createdAt: Date;
  }[]> {
    if (process.env.NODE_ENV !== "development") {
      throw new Error("SMS outbox is available only in development mode");
    }

    const query = queryData.smsQuery || {};
    const smsArray = await SmsOutboxModel.getSmsArray(query);

    const responseArray: {
      smsId: string;
      mobileNumber: string;
      message: string;
      otpCode: string;
      createdAt: Date;
    }[] = [];

    for (const sms of smsArray) {
      responseArray.push({
        smsId: sms.smsId,
        mobileNumber: "******" + sms.mobileNumber.slice(-4),
        message: sms.message,
        otpCode: sms.otpCode,
        createdAt: sms.createdAt
      });
    }

    return responseArray;
  }
}
