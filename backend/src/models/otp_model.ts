
import mongoose, { Schema } from "mongoose";
import { randomUUID } from "node:crypto";

export interface IOtp {
  otpId: string;
  mobileNumber: string;
  otpHash: string;
  expiryTime: Date;
  attemptCount: number;
  lastSentAt: Date;
}

export interface IOtpInput {
  mobileNumber: string;
  otpHash: string;
  expiryTime: Date;
  attemptCount: number;
  lastSentAt: Date;
}

interface IOtpCooldown {
  mobileNumber: string;
  lastClaimedAt: Date;
  claimId: string;
}

const otpSchema = new Schema<IOtp>(
  {
    otpId: {
      type: String,
      required: true,
      unique: true,
      default: function (): string {
        return randomUUID().toString();
      }
    },
    mobileNumber: {
      type: String,
      required: true,
      unique: true,
      trim: true
    },
    otpHash: {
      type: String,
      required: true,
      trim: true
    },
    expiryTime: {
      type: Date,
      required: true
    },
    attemptCount: {
      type: Number,
      required: true,
      default: 0
    },
    lastSentAt: {
      type: Date,
      required: true,
      default: Date.now
    }
  },
  {
    timestamps: true,
    collection: "otp"
  }
);

otpSchema.index(
  { expiryTime: 1 },
  { expireAfterSeconds: 0 }
);

const otpCooldownSchema = new Schema<IOtpCooldown>(
  {
    mobileNumber: {
      type: String,
      required: true,
      unique: true,
      trim: true
    },
    lastClaimedAt: {
      type: Date,
      required: true
    },
    claimId: {
      type: String,
      required: true
    }
  },
  {
    timestamps: true,
    collection: "otp_resend_cooldown"
  }
);

otpCooldownSchema.index(
  { lastClaimedAt: 1 },
  { expireAfterSeconds: 86400 }
);

const otpMongooseModel: mongoose.Model<IOtp> =
  (mongoose.models.Otp as mongoose.Model<IOtp>) ||
  mongoose.model<IOtp>("Otp", otpSchema);

const otpCooldownMongooseModel: mongoose.Model<IOtpCooldown> =
  (mongoose.models.OtpCooldown as mongoose.Model<IOtpCooldown>) ||
  mongoose.model<IOtpCooldown>("OtpCooldown", otpCooldownSchema);

export class OtpModel {
  public static async getOtpByMobileNumber(requestData: {
    mobileNumber: string;
  }): Promise<IOtp | null> {
    const otp = await otpMongooseModel
      .findOne({
        mobileNumber: requestData.mobileNumber
      })
      .lean<IOtp>()
      .exec();

    return otp;
  }

  public static async saveOtp(requestData: {
    otp: IOtpInput;
  }): Promise<IOtp> {
    const otpData = requestData.otp;

    const savedOtp = await otpMongooseModel
      .findOneAndUpdate(
        {
          mobileNumber: otpData.mobileNumber
        },
        {
          $set: {
            otpHash: otpData.otpHash,
            expiryTime: otpData.expiryTime,
            attemptCount: otpData.attemptCount,
            lastSentAt: otpData.lastSentAt
          },
          $setOnInsert: {
            otpId: randomUUID().toString()
          }
        },
        {
          upsert: true,
          returnDocument: "after",
          runValidators: true
        }
      )
      .lean<IOtp>()
      .exec();

    if (!savedOtp) {
      throw new Error("Failed to save OTP");
    }

    return savedOtp;
  }

  public static async incrementAttemptCount(requestData: {
    mobileNumber: string;
    otpHash: string;
  }): Promise<IOtp | null> {
    const updatedOtp = await otpMongooseModel
      .findOneAndUpdate(
        {
          mobileNumber: requestData.mobileNumber,
          otpHash: requestData.otpHash,
          attemptCount: {
            $lt: 3
          },
          expiryTime: {
            $gt: new Date()
          }
        },
        {
          $inc: {
            attemptCount: 1
          }
        },
        {
          returnDocument: "after"
        }
      )
      .lean<IOtp>()
      .exec();

    return updatedOtp;
  }

  public static async consumeOtp(requestData: {
    mobileNumber: string;
    otpHash: string;
  }): Promise<boolean> {
    const result = await otpMongooseModel.deleteOne({
      mobileNumber: requestData.mobileNumber,
      otpHash: requestData.otpHash,
      expiryTime: {
        $gt: new Date()
      },
      attemptCount: {
        $lt: 3
      }
    }).exec();

    return result.deletedCount === 1;
  }

  public static async deleteOtp(requestData: {
    mobileNumber: string;
  }): Promise<void> {
    await otpMongooseModel
      .deleteOne({
        mobileNumber: requestData.mobileNumber
      })
      .exec();
  }

  public static async claimResendCooldown(requestData: {
    mobileNumber: string;
  }): Promise<{ claimId: string; remainingSeconds: number }> {
    const mobileNumber = requestData.mobileNumber;
    const now = new Date();
    const cutoff = new Date(now.getTime() - 30000);
    const claimId = randomUUID();

    const updatedCooldown = await otpCooldownMongooseModel
      .findOneAndUpdate(
        {
          mobileNumber: mobileNumber,
          lastClaimedAt: {
            $lte: cutoff
          }
        },
        {
          $set: {
            lastClaimedAt: now,
            claimId: claimId
          }
        },
        {
          returnDocument: "after"
        }
      )
      .lean<IOtpCooldown>()
      .exec();

    if (updatedCooldown) {
      return {
        claimId: updatedCooldown.claimId,
        remainingSeconds: 0
      };
    }

    try {
      await otpCooldownMongooseModel.create({
        mobileNumber: mobileNumber,
        lastClaimedAt: now,
        claimId: claimId
      });

      return {
        claimId: claimId,
        remainingSeconds: 0
      };
    } catch (error: unknown) {
      const duplicateKeyError =
        typeof error === "object" &&
        error !== null &&
        "code" in error &&
        error.code === 11000;

      if (!duplicateKeyError) {
        throw error;
      }
    }

    const existingCooldown = await otpCooldownMongooseModel
      .findOne({
        mobileNumber: mobileNumber
      })
      .lean<IOtpCooldown>()
      .exec();

    if (!existingCooldown) {
      throw new Error("Unable to claim OTP resend cooldown");
    }

    const elapsedMilliseconds =
      Date.now() - new Date(existingCooldown.lastClaimedAt).getTime();

    const remainingSeconds = Math.ceil(
      (30000 - elapsedMilliseconds) / 1000
    );

    if (remainingSeconds > 0) {
      throw new Error(
        "Please wait " +
          remainingSeconds +
          " seconds before requesting a new OTP"
      );
    }

    throw new Error("Unable to claim OTP resend cooldown. Please try again");
  }

  public static async releaseResendCooldown(requestData: {
    mobileNumber: string;
    claimId: string;
  }): Promise<void> {
    await otpCooldownMongooseModel
      .deleteOne({
        mobileNumber: requestData.mobileNumber,
        claimId: requestData.claimId
      })
      .exec();
  }
}
