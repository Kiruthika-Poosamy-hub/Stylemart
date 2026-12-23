
import type { Request, Response } from "express";
import { PerformanceService } from "../services/performance_service.js";

export class PerformanceController {
  public static async ioGetPerformanceReport(req: Request, res: Response): Promise<void> {
    try {
      const performanceQuery = req.body.performanceQuery || req.body || {};

      const report = await PerformanceService.getPerformanceReport({
        performanceQuery: performanceQuery
      });

      res.status(200).json({
        success: true,
        data: report
      });
    } catch (error: unknown) {
      const message = error instanceof Error
        ? error.message
        : "Failed to generate performance report";

      res.status(500).json({
        success: false,
        message: message
      });
    }
  }
}
