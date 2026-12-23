
import type { Request, Response } from "express";
import { SeedService } from "../services/seed_service.js";

export class SeedController {
  public static async ioSeedInitialData(req: Request, res: Response): Promise<void> {
    try {
      const result = await SeedService.seedInitialData();

      res.status(200).json({
        success: true,
        message: result.message
      });
    } catch (error: unknown) {
      const message = error instanceof Error ? error.message : "Failed to seed data";

      res.status(500).json({
        success: false,
        message: message
      });
    }
  }
}
