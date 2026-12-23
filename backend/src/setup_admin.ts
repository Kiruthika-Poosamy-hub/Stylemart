
import "dotenv/config";
import { createInterface } from "node:readline/promises";
import { stdin, stdout } from "node:process";
import mongoose from "mongoose";
import { Database } from "./config/database.js";
import { UserModel } from "./models/user_model.js";

async function ioSetupAdmin(): Promise<void> {
  const ioPrompt = createInterface({
    input: stdin,
    output: stdout
  });

  try {
    const adminCount = await UserModel.getUserCount({
      roleArray: "admin"
    });

    if (adminCount > 0) {
      console.log("An admin account already exists. Setup stopped.");
      return;
    }

    const userName = (
      await ioPrompt.question("Enter admin user name: ")
    ).trim();

    const mobileNumber = (
      await ioPrompt.question("Enter admin mobile number (10 digits): ")
    ).trim();

    if (userName.length < 2 || userName.length > 100) {
      throw new Error("Admin user name must contain 2 to 100 characters");
    }

    if (!/^[0-9]{10}$/.test(mobileNumber)) {
      throw new Error("Enter a valid 10-digit mobile number");
    }

    const existingUser = await UserModel.getUserByMobileNumber({
      mobileNumber: mobileNumber
    });

    if (existingUser) {
      console.log("This mobile number is already registered.");
      return;
    }

    await UserModel.createUser({
      user: {
        mobileNumber: mobileNumber,
        userName: userName,
        roleArray: ["admin"]
      }
    });

    console.log("Initial admin user created successfully.");
  } catch (error: unknown) {
    const message = error instanceof Error
      ? error.message
      : "Admin setup failed";

    console.error("Admin setup failed:", message);
    process.exitCode = 1;
  } finally {
    ioPrompt.close();
    await mongoose.disconnect();
  }
}

async function ioMain(): Promise<void> {
  await Database.connect();
  await ioSetupAdmin();
}

ioMain().catch(function (error: unknown): void {
  const message = error instanceof Error
    ? error.message
    : "Unable to connect to the database";

  console.error(message);
  process.exitCode = 1;
  mongoose.disconnect();
});
