import mongoose, { Schema } from "mongoose";
import { randomUUID } from "node:crypto";

export interface ISmsOutbox {
  smsId: string;
  mobileNumber: string;
  message: string;
  otpCode: string;
  createdAt: Date;
}

export interface ISmsInput {
  mobileNumber: string;
  message: string;
  otpCode: string;
}

const smsOutboxSchema = new Schema<ISmsOutbox>(
  {
    smsId: {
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
      trim: true
    },
    message: {
      type: String,
      required: true
    },
    otpCode: {
      type: String,
      required: true
    }
  },
  {
    timestamps: true,
    collection: "sms_outbox"
  }
);

const smsOutboxMongooseModel: mongoose.Model<ISmsOutbox> =
  (mongoose.models.SmsOutbox as mongoose.Model<ISmsOutbox>) ||
  mongoose.model<ISmsOutbox>("SmsOutbox", smsOutboxSchema);

export class SmsOutboxModel {
  public static async createSms(smsData: {
    sms: ISmsInput;
  }): Promise<ISmsOutbox> {
    const smsRecord = await smsOutboxMongooseModel.create(smsData.sms);

    return smsRecord.toObject() as ISmsOutbox;
  }

  public static async getSmsArray(smsQuery: {
    mobileNumber?: string;
    limit?: number;
  }): Promise<ISmsOutbox[]> {
    const filter: Record<string, unknown> = {};

    if (smsQuery.mobileNumber && smsQuery.mobileNumber.trim().length > 0) {
      filter.mobileNumber = smsQuery.mobileNumber.trim();
    }

    const maxResults = smsQuery.limit || 50;

    const smsArray = await smsOutboxMongooseModel
      .find(filter)
      .sort({ createdAt: -1 })
      .limit(maxResults)
      .lean<ISmsOutbox[]>()
      .exec();

    return smsArray;
  }
}
