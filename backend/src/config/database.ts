
import mongoose from "mongoose";

export class Database {
  public static async connect(): Promise<void> {
    const mongoUri = process.env.MONGO_URI;

    if (!mongoUri) {
      throw new Error("MONGO_URI is not configured");
    }

    await mongoose.connect(mongoUri);

    console.log("MongoDB connected successfully");
  }
}
